import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../providers/notification_provider.dart';

class ProfileNotificationsCard extends ConsumerWidget {
  const ProfileNotificationsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationState = ref.watch(notificationProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themePrimary = Theme.of(context).colorScheme.primary;

    return GlassSurface(
      padding: const EdgeInsets.all(18),
      borderRadius: BorderRadius.circular(20),
      tintColor: isDark ? const Color(0xFF141418) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: themePrimary.withValues(alpha: isDark ? 0.22 : 0.12),
                  border: Border.all(
                    color: themePrimary.withValues(alpha: isDark ? 0.40 : 0.25),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.notifications_active_rounded,
                    size: 22,
                    color: themePrimary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Alertas de Nuty: Asistencia y Reportes',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.mineralInk,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tolerancia de 15 min y recordatorios de reportes',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 12,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: notificationState.isEnabled,
                activeTrackColor: themePrimary,
                onChanged: (val) async {
                  HapticFeedback.lightImpact();
                  await ref
                      .read(notificationProvider.notifier)
                      .setNotificationsEnabled(val);
                },
              ),
            ],
          ),
          if (notificationState.isEnabled && !notificationState.isDeviceGranted) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.amberTolerance.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.amberTolerance.withValues(alpha: 0.40),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.amberTolerance,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'El permiso está bloqueado en Android.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.amberTolerance,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.read(notificationProvider.notifier).openSettings(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Abrir Ajustes',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : Colors.black.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('⏰ ', style: TextStyle(fontSize: 13)),
                    Expanded(
                      child: Text(
                        'Tolerancia de Entrada (+15 min): Aviso automático si no has checado entrada 15 minutos después de tu hora de inicio según tu horario pactado.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.slateMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('📝 ', style: TextStyle(fontSize: 13)),
                    Expanded(
                      child: Text(
                        'Primeros 5 días hábiles (09:00 AM): Llenado del reporte mensual (sin contar fines de semana ni festivos).',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.slateMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('📤 ', style: TextStyle(fontSize: 13)),
                    Expanded(
                      child: Text(
                        'Últimos 3 días hábiles (10:00 AM): Subida de tu reporte firmado a la plataforma de la universidad.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.slateMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('📅 ', style: TextStyle(fontSize: 13)),
                    Expanded(
                      child: Text(
                        'Eventos del Calendario: Aviso al agendarse una nueva actividad y recordatorio un día antes (6:00 PM) y el día del evento.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.slateMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 13,
                      color: themePrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Horario oficial: Villahermosa, Tabasco (UTC-6)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: themePrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (notificationState.isEnabled) ...[
            const SizedBox(height: 12),
            _MonthlyReportPauseSection(
              isFilledMuted: notificationState.isReportFilledMutedThisMonth,
              isUploadedMuted: notificationState.isReportUploadedMutedThisMonth,
              isDark: isDark,
              themePrimary: themePrimary,
              onToggleFilled: (val) async {
                HapticFeedback.selectionClick();
                await ref
                    .read(notificationProvider.notifier)
                    .setReportFilledMutedThisMonth(val);
              },
              onToggleUploaded: (val) async {
                HapticFeedback.selectionClick();
                await ref
                    .read(notificationProvider.notifier)
                    .setReportUploadedMutedThisMonth(val);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthlyReportPauseSection extends StatelessWidget {
  final bool isFilledMuted;
  final bool isUploadedMuted;
  final bool isDark;
  final Color themePrimary;
  final ValueChanged<bool> onToggleFilled;
  final ValueChanged<bool> onToggleUploaded;

  static const List<String> _monthsEs = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  const _MonthlyReportPauseSection({
    required this.isFilledMuted,
    required this.isUploadedMuted,
    required this.isDark,
    required this.themePrimary,
    required this.onToggleFilled,
    required this.onToggleUploaded,
  });

  @override
  Widget build(BuildContext context) {
    final currentMonthName = _monthsEs[DateTime.now().month - 1];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppColors.stoneBorder.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.task_alt_rounded,
                size: 15,
                color: themePrimary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '¿Ya cumpliste tu reporte de $currentMonthName?',
                  style: TextStyle(
                    fontFamily: AppTheme.brandFont,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.mineralInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Pausa los avisos solo por este mes; se reactivarán automáticamente el próximo mes.',
            style: TextStyle(
              fontSize: 11,
              height: 1.3,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.slateMuted,
            ),
          ),
          const SizedBox(height: 10),
          _PauseOptionTile(
            title: 'Ya capturé mi reporte',
            subtitle: isFilledMuted
                ? 'Pausado en $currentMonthName · Se reactiva el próximo mes'
                : 'Silenciar avisos de inicio de mes (días 1–5)',
            isMuted: isFilledMuted,
            isDark: isDark,
            themePrimary: themePrimary,
            onTap: () => onToggleFilled(!isFilledMuted),
          ),
          const SizedBox(height: 8),
          _PauseOptionTile(
            title: 'Ya subí mi reporte firmado',
            subtitle: isUploadedMuted
                ? 'Pausado en $currentMonthName · Se reactiva el próximo mes'
                : 'Silenciar avisos de cierre de mes (últimos 3 días)',
            isMuted: isUploadedMuted,
            isDark: isDark,
            themePrimary: themePrimary,
            onTap: () => onToggleUploaded(!isUploadedMuted),
          ),
        ],
      ),
    );
  }
}

class _PauseOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isMuted;
  final bool isDark;
  final Color themePrimary;
  final VoidCallback onTap;

  const _PauseOptionTile({
    required this.title,
    required this.subtitle,
    required this.isMuted,
    required this.isDark,
    required this.themePrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.statusOnTime;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isMuted
              ? activeColor.withValues(alpha: isDark ? 0.18 : 0.12)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white.withValues(alpha: 0.85)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isMuted
                ? activeColor.withValues(alpha: 0.55)
                : (isDark ? Colors.white12 : AppColors.stoneBorder),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isMuted
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: isMuted
                  ? activeColor
                  : (isDark ? Colors.white38 : AppColors.slateMuted),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isMuted
                          ? activeColor
                          : (isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.mineralInk),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.slateMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
