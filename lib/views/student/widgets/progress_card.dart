import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/skippy_quotes.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/progress_bar_style.dart';
import '../../../models/student.dart';
import '../../../providers/color_theme_provider.dart';
import '../../../providers/glass_settings_provider.dart';
import 'freedom_dialog.dart';

class ProgressCard extends ConsumerWidget {
  final Student student;
  final ProgressBarStyle barStyle;

  const ProgressCard({
    super.key,
    required this.student,
    this.barStyle = ProgressBarStyle.defaultStyle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorPalette = ref.watch(colorThemeProvider);
    final activeThemeColor = isDark
        ? (colorPalette.isDefault ? AppColors.signalAqua : colorPalette.accent)
        : colorPalette.primary;

    final percentage = student.progressPercentage;
    final isCompleted = student.isCompleted;
    final targetRatio = (percentage / 100).clamp(0.0, 1.0);

    return GlassSurface(
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(16),
      enableRefraction: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: targetRatio),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        builder: (context, animatedRatio, _) {
          final animatedPercentage = (animatedRatio * 100);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Modalidad / Programa
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: activeThemeColor.withValues(
                        alpha: isDark ? 0.3 : 0.08,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.stoneBorder,
                      ),
                    ),
                    child: Text(
                      student.studentTypeFormatted.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: activeThemeColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  // Porcentaje animado
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppColors.statusOnTime.withValues(alpha: 0.15)
                          : activeThemeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${animatedPercentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isCompleted
                            ? AppColors.statusOnTime
                            : activeThemeColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Horas acumuladas vs requeridas
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    student.accumulatedHours.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '/ ${student.requiredHours.toStringAsFixed(0)} hrs',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.slateMuted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!isCompleted)
                    Expanded(
                      child: Text(
                        'Faltan ${student.remainingHours.toStringAsFixed(1)} hrs',
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.slateMuted,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              // Barra de progreso animada con estilo configurable
              Builder(
                builder: (context) {
                  final barColor = isCompleted
                      ? AppColors.statusOnTime
                      : activeThemeColor;

                  final bar = StyledProgressBar(
                    ratio: animatedRatio,
                    barColor: barColor,
                    isDark: isDark,
                    style: barStyle,
                    height: 12,
                  );

                  final reduceAnimations =
                      ref.watch(
                        glassSettingsProvider.select(
                          (s) => s.reduceDecorativeAnimations,
                        ),
                      ) ||
                      MediaQuery.disableAnimationsOf(context);

                  if (barStyle == ProgressBarStyle.defaultStyle &&
                      !reduceAnimations) {
                    return RepaintBoundary(
                      child: bar
                          .animate(onPlay: (c) => c.repeat())
                          .shimmer(
                            delay: 1400.ms,
                            duration: 2200.ms,
                            color: Colors.white.withValues(alpha: 0.28),
                            curve: Curves.easeInOutCubic,
                          ),
                    );
                  }
                  return bar;
                },
              ),
              if (!isCompleted) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: activeThemeColor.withValues(
                      alpha: isDark ? 0.14 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        percentage < 25
                            ? Icons.rocket_launch_rounded
                            : percentage < 50
                            ? Icons.trending_up_rounded
                            : percentage < 75
                            ? Icons.local_fire_department_rounded
                            : Icons.emoji_events_rounded,
                        size: 16,
                        color: activeThemeColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          SkippyQuotes.getProgressMotivation(
                            percentage,
                            student.id,
                          ),
                          style: TextStyle(
                            fontFamily: AppTheme.brandFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                            color: isDark
                                ? AppColors.darkTextPrimary.withValues(
                                    alpha: 0.90,
                                  )
                                : AppColors.mineralInk.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (isCompleted) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.statusOnTime.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.statusOnTime.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.celebration_rounded,
                        color: AppColors.statusOnTime,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          '¡Felicidades! Has completado la meta de horas requeridas.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.statusOnTime,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => FreedomDialog.show(
                      context,
                      studentType: student.studentType,
                      studentTypeFormatted: student.studentTypeFormatted,
                      studentId: student.id,
                      accumulatedHours: student.accumulatedHours,
                      requiredHours: student.requiredHours,
                    ),
                    icon: const Icon(
                      Icons.workspace_premium_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'TRAMITAR CARTA DE LIBERACIÓN',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.statusOnTime,
                      foregroundColor: Colors.white,
                      iconColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
