import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../models/completion_estimate.dart';
import '../../../providers/color_theme_provider.dart';
import '../../../providers/completion_estimate_provider.dart';
import '../../../providers/schedule_provider.dart';
import 'completion_time_units_row.dart';
import 'nuty_pace_banner.dart';

/// Tarjeta del Dashboard que estima en cuánto tiempo (meses, días y horas)
/// completará sus horas el estudiante según su programa, horario y asistencias.
class CompletionEstimateCard extends ConsumerStatefulWidget {
  const CompletionEstimateCard({super.key});

  @override
  ConsumerState<CompletionEstimateCard> createState() =>
      _CompletionEstimateCardState();
}

class _CompletionEstimateCardState
    extends ConsumerState<CompletionEstimateCard> {
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final estimate = ref.watch(completionEstimateProvider);
    if (estimate == null) return const SizedBox.shrink();

    final isScheduleLoading = ref.watch(
      scheduleProvider.select((s) => s.isLoading && s.schedules.isEmpty),
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorPalette = ref.watch(colorThemeProvider);
    final accentColor = isDark
        ? (colorPalette.isDefault ? AppColors.signalAqua : colorPalette.accent)
        : colorPalette.primary;
    final titleColor = isDark ? AppColors.darkTextPrimary : AppColors.mineralInk;
    final subColor = isDark ? AppColors.darkTextSecondary : AppColors.slateMuted;

    if (isScheduleLoading && !estimate.hasEstimate) {
      return GlassSurface(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        borderRadius: BorderRadius.circular(16),
        enableRefraction: true,
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: accentColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Calculando tiempo estimado de término...',
                style: TextStyle(
                  fontFamily: AppTheme.brandFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: subColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (estimate.isCompleted) {
      return GlassSurface(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        borderRadius: BorderRadius.circular(16),
        enableRefraction: true,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.statusOnTime.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.verified_rounded,
                color: AppColors.statusOnTime,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tiempo restante · ${estimate.programLabel}',
                    style: TextStyle(
                      fontFamily: AppTheme.brandFont,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    '0 meses, 0 días y 0 horas · ¡Meta completada!',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.statusOnTime,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return GlassSurface(
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(16),
      enableRefraction: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado + insignia de fuente
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.22 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.timelapse_rounded,
                  size: 19,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tiempo estimado',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${estimate.programLabel} · ${estimate.remainingHours.toStringAsFixed(1)} hrs por cubrir',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _SourcePill(
                label: estimate.sourceLabel,
                accentColor: accentColor,
                isDark: isDark,
              ),
            ],
          ),

          const SizedBox(height: 14),

          if (!estimate.hasEstimate)
            NutyPaceBanner(
              estimate: estimate,
              fallbackAccentColor: accentColor,
            )
          else ...[
            // Trío principal: Meses · Días · Horas
            CompletionTimeUnitsRow(
              estimate: estimate,
              accentColor: accentColor,
            ),

            const SizedBox(height: 12),

            // Fecha estimada y número aproximado de sesiones
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : accentColor.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    size: 16,
                    color: accentColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontFamily: AppTheme.brandFont,
                          fontSize: 12.5,
                          color: subColor,
                        ),
                        children: [
                          const TextSpan(text: 'Término aprox. '),
                          TextSpan(
                            text: estimate.estimatedCompletionDate != null
                                ? AppDateUtils.formatMediumDate(
                                    estimate.estimatedCompletionDate!,
                                  )
                                : 'Por definir',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (estimate.estimatedRemainingSessions > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      '~${estimate.estimatedRemainingSessions} ${estimate.estimatedRemainingSessions == 1 ? 'sesión' : 'sesiones'}',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Diagnóstico de ritmo + frase personalizada de Nuty
            NutyPaceBanner(
              estimate: estimate,
              fallbackAccentColor: accentColor,
            ),

            const SizedBox(height: 8),

            // Botón para expandir o contraer el desglose del cálculo
            InkWell(
              onTap: () => setState(() => _showDetails = !_showDetails),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ritmo estimado: ${estimate.effectiveWeeklyHours.toStringAsFixed(1)} hrs/sem',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: subColor,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _showDetails ? 'Ocultar detalle' : 'Ver detalle',
                          style: TextStyle(
                            fontFamily: AppTheme.brandFont,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          _showDetails
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: accentColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _EstimateBreakdownSection(
                  estimate: estimate,
                  accentColor: accentColor,
                  titleColor: titleColor,
                  subColor: subColor,
                  isDark: isDark,
                ),
              ),
              crossFadeState: _showDetails
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 220),
            ),
          ],
        ],
      ),
    );
  }
}

class _SourcePill extends StatelessWidget {
  final String label;
  final Color accentColor;
  final bool isDark;

  const _SourcePill({
    required this.label,
    required this.accentColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDark ? 0.20 : 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTheme.brandFont,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: accentColor,
        ),
      ),
    );
  }
}

class _EstimateBreakdownSection extends StatelessWidget {
  final CompletionEstimate estimate;
  final Color accentColor;
  final Color titleColor;
  final Color subColor;
  final bool isDark;

  const _EstimateBreakdownSection({
    required this.estimate,
    required this.accentColor,
    required this.titleColor,
    required this.subColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final pacePercent = (estimate.paceMultiplier * 100).round();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppColors.stoneBorder.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          _DetailRow(
            label: 'Programa y meta',
            value:
                '${estimate.programLabel} (${estimate.requiredHours.toStringAsFixed(0)} hrs)',
            titleColor: titleColor,
            subColor: subColor,
          ),
          const SizedBox(height: 6),
          _DetailRow(
            label: 'Horario pactado',
            value: estimate.scheduledDaysPerWeek > 0
                ? '${estimate.scheduledDaysPerWeek} días · ${estimate.scheduledWeeklyHours.toStringAsFixed(1)} hrs/sem'
                : 'Sin horario configurado',
            titleColor: titleColor,
            subColor: subColor,
          ),
          if (estimate.historicalAverageSessionHours != null) ...[
            const SizedBox(height: 6),
            _DetailRow(
              label: 'Promedio real por día',
              value:
                  '${estimate.historicalAverageSessionHours!.toStringAsFixed(1)} hrs (${estimate.validHistorySessions} días)',
              titleColor: titleColor,
              subColor: subColor,
            ),
          ],
          if (estimate.source == EstimationSource.scheduleAndHistory) ...[
            const SizedBox(height: 6),
            _DetailRow(
              label: 'Factor de ritmo real',
              value: '$pacePercent% sobre tu horario',
              titleColor: titleColor,
              subColor: subColor,
            ),
          ],
          if (estimate.holidaysSkipped > 0) ...[
            const SizedBox(height: 6),
            _DetailRow(
              label: 'Días festivos descontados',
              value:
                  '${estimate.holidaysSkipped} ${estimate.holidaysSkipped == 1 ? 'feriado oficial' : 'feriados oficiales'}',
              titleColor: titleColor,
              subColor: subColor,
            ),
          ],
          if (estimate.source == EstimationSource.scheduleOnly ||
              estimate.source == EstimationSource.historyOnly) ...[
            const SizedBox(height: 8),
            Divider(
              height: 1,
              color: isDark ? Colors.white12 : AppColors.stoneBorder,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 14, color: accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    estimate.source == EstimationSource.scheduleOnly
                        ? 'Se ajustará a tu ritmo real al acumular al menos 3 asistencias registradas.'
                        : 'Configura tus días en Horario para una proyección más precisa.',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.3,
                      color: subColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color titleColor;
  final Color subColor;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.titleColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: TextStyle(fontSize: 11.5, color: subColor),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTheme.brandFont,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
      ],
    );
  }
}
