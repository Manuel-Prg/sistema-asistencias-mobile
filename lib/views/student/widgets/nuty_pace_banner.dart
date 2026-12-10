import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/skippy_quotes.dart';
import '../../../models/completion_estimate.dart';

/// Banner con diagnóstico visual del ritmo (acorde a tus tiempos, necesitas
/// ajustarte más o vas mal) acompañado de Nuty y su frase personalizada.
class NutyPaceBanner extends StatelessWidget {
  final CompletionEstimate estimate;
  final Color fallbackAccentColor;
  final bool compact;

  const NutyPaceBanner({
    super.key,
    required this.estimate,
    required this.fallbackAccentColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = colorForStatus(
      estimate.paceStatus,
      fallbackAccentColor,
    );
    final icon = _iconForStatus(estimate.paceStatus);
    final nutyAsset = _nutyAssetForStatus(estimate.paceStatus);
    final quote = SkippyQuotes.getPaceEstimateQuote(
      estimate.paceStatus,
      studentId: estimate.studentId,
      studentType: estimate.studentType,
    );

    final textColor = isDark
        ? AppColors.darkTextPrimary.withValues(alpha: 0.92)
        : AppColors.mineralInk.withValues(alpha: 0.88);

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: statusColor.withValues(alpha: isDark ? 0.36 : 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar de Nuty con pose acorde al estado
          Container(
            width: compact ? 38 : 44,
            height: compact ? 38 : 44,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor.withValues(alpha: isDark ? 0.24 : 0.14),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.45),
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                nutyAsset,
                fit: BoxFit.contain,
                cacheWidth: 96,
                errorBuilder: (_, _, _) => Icon(
                  icon,
                  size: compact ? 20 : 22,
                  color: statusColor,
                ),
              ),
            ),
          ),
          SizedBox(width: compact ? 10 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: compact ? 14 : 15, color: statusColor),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        estimate.paceStatusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.brandFont,
                          fontSize: compact ? 12 : 13,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 3 : 4),
                Text(
                  '“$quote”',
                  style: TextStyle(
                    fontFamily: AppTheme.brandFont,
                    fontSize: compact ? 11 : 12,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Color colorForStatus(
    PaceHealthStatus status,
    Color fallbackAccentColor,
  ) {
    switch (status) {
      case PaceHealthStatus.onTrack:
      case PaceHealthStatus.completed:
        return AppColors.statusOnTime;
      case PaceHealthStatus.needsAdjustment:
        return AppColors.amberTolerance;
      case PaceHealthStatus.fallingBehind:
        return AppColors.terracottaRule;
      case PaceHealthStatus.insufficientData:
        return fallbackAccentColor;
    }
  }

  static IconData _iconForStatus(PaceHealthStatus status) {
    switch (status) {
      case PaceHealthStatus.onTrack:
        return Icons.check_circle_rounded;
      case PaceHealthStatus.needsAdjustment:
        return Icons.tune_rounded;
      case PaceHealthStatus.fallingBehind:
        return Icons.warning_amber_rounded;
      case PaceHealthStatus.completed:
        return Icons.verified_rounded;
      case PaceHealthStatus.insufficientData:
        return Icons.calendar_month_rounded;
    }
  }

  static String _nutyAssetForStatus(PaceHealthStatus status) {
    switch (status) {
      case PaceHealthStatus.onTrack:
      case PaceHealthStatus.completed:
        return 'assets/images/nuty/nuty-pose-1.png';
      case PaceHealthStatus.needsAdjustment:
      case PaceHealthStatus.insufficientData:
        return 'assets/images/nuty/nuty-pose-2.webp';
      case PaceHealthStatus.fallingBehind:
        return 'assets/images/nuty/nuty-pose-3.webp';
    }
  }
}
