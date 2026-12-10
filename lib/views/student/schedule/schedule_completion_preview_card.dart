import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../models/completion_estimate.dart';
import '../../../models/student_schedule.dart';
import '../../../providers/color_theme_provider.dart';
import '../../../providers/schedule_provider.dart';
import '../../../providers/student_provider.dart';
import '../../../services/completion_estimate_service.dart';
import '../widgets/completion_time_units_row.dart';
import '../widgets/nuty_pace_banner.dart';
import 'day_schedule_form.dart';

/// Vista previa en vivo dentro de "Tu Horario Semanal": recalcula al instante
/// cuántos meses, días y horas tomaría completar el programa al agregar o quitar
/// días/horas del calendario, tomando en cuenta el historial de asistencias.
class ScheduleCompletionPreviewCard extends ConsumerWidget {
  final List<DayScheduleForm> draftDays;

  const ScheduleCompletionPreviewCard({
    super.key,
    required this.draftDays,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider.select((s) => s.student));
    if (student == null) return const SizedBox.shrink();

    final allRecords = ref.watch(studentProvider.select((s) => s.allRecords));
    final savedSchedules = ref.watch(
      scheduleProvider.select((s) => s.schedules),
    );

    final draftSchedules = draftDays
        .map(
          (f) => StudentSchedule(
            id: 'draft_${f.dayOfWeek}',
            studentId: student.id,
            dayOfWeek: f.dayOfWeek,
            startTime: f.startTime,
            endTime: f.endTime,
            isActive: f.isActive,
          ),
        )
        .toList();

    final draftEstimate = CompletionEstimateService.calculate(
      student: student,
      schedules: draftSchedules,
      baselineSchedules: savedSchedules,
      attendanceRecords: allRecords,
    );

    // Comparación contra el horario actualmente guardado para mostrar ganancia/diferencia
    int? daysDelta;
    if (!draftEstimate.isCompleted &&
        draftEstimate.estimatedCompletionDate != null &&
        savedSchedules.any((s) => s.isActive)) {
      final savedEstimate = CompletionEstimateService.calculate(
        student: student,
        schedules: savedSchedules,
        baselineSchedules: savedSchedules,
        attendanceRecords: allRecords,
      );
      if (savedEstimate.estimatedCompletionDate != null) {
        final diff = draftEstimate.estimatedCompletionDate!
            .difference(savedEstimate.estimatedCompletionDate!)
            .inDays;
        if (diff != 0) {
          daysDelta = diff;
        }
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = ref.watch(colorThemeProvider);
    final accentColor = isDark
        ? (palette.isDefault ? AppColors.signalAqua : palette.accent)
        : palette.primary;
    final titleColor = isDark ? AppColors.darkTextPrimary : AppColors.mineralInk;
    final subColor = isDark ? AppColors.darkTextSecondary : AppColors.slateMuted;

    final hasActiveDraftDays = draftDays.any((d) => d.isActive);

    return GlassSurface(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_graph_rounded,
                size: 18,
                color: accentColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Proyección con este horario',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                    Text(
                      '${draftEstimate.programLabel} · ${draftEstimate.remainingHours.toStringAsFixed(1)} hrs restantes',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (daysDelta != null)
                _DeltaBadge(daysDelta: daysDelta)
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.20 : 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    draftEstimate.sourceLabel,
                    style: TextStyle(
                      fontFamily: AppTheme.brandFont,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (draftEstimate.isCompleted)
            Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 18,
                  color: AppColors.statusOnTime,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '¡Ya completaste tus ${draftEstimate.requiredHours.toStringAsFixed(0)} hrs de ${draftEstimate.programLabel}!',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.statusOnTime,
                    ),
                  ),
                ),
              ],
            )
          else if (!hasActiveDraftDays)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: isDark ? 0.14 : 0.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.touch_app_rounded, size: 16, color: accentColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Activa al menos un día abajo para ver en cuántos meses, días y horas terminarías.',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: subColor,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            CompletionTimeUnitsRow(
              estimate: draftEstimate,
              accentColor: accentColor,
              compact: true,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.event_available_rounded,
                  size: 15,
                  color: accentColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    draftEstimate.estimatedCompletionDate != null
                        ? 'Terminarías aprox. el ${AppDateUtils.formatMediumDate(draftEstimate.estimatedCompletionDate!)}'
                        : 'Calculando fecha estimada',
                    style: TextStyle(
                      fontFamily: AppTheme.brandFont,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${draftEstimate.effectiveWeeklyHours.toStringAsFixed(1)} hrs/sem',
                  style: TextStyle(
                    fontFamily: AppTheme.brandFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: subColor,
                  ),
                ),
              ],
            ),
            if (draftEstimate.source == EstimationSource.scheduleAndHistory) ...[
              const SizedBox(height: 6),
              Text(
                'Ajustado a tu historial (${draftEstimate.validHistorySessions} asistencias · ${(draftEstimate.paceMultiplier * 100).round()}% del ritmo pactado).',
                style: TextStyle(
                  fontSize: 10.5,
                  color: subColor,
                ),
              ),
            ],
            const SizedBox(height: 10),
            NutyPaceBanner(
              estimate: draftEstimate,
              fallbackAccentColor: accentColor,
              compact: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _DeltaBadge extends StatelessWidget {
  final int daysDelta;

  const _DeltaBadge({required this.daysDelta});

  @override
  Widget build(BuildContext context) {
    final isFaster = daysDelta < 0;
    final absDays = daysDelta.abs();
    final color = isFaster ? AppColors.statusOnTime : AppColors.amberTolerance;
    final label = isFaster
        ? '$absDays ${absDays == 1 ? 'día' : 'días'} antes'
        : '+$absDays ${absDays == 1 ? 'día' : 'días'}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isFaster
                ? Icons.trending_down_rounded
                : Icons.trending_up_rounded,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.brandFont,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
