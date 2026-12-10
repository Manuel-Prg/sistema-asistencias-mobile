import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/completion_estimate.dart';

/// Fila de 3 métricas principales (Meses, Días y Horas) reutilizable
/// entre el Dashboard y la vista previa en vivo de Horario.
class CompletionTimeUnitsRow extends StatelessWidget {
  final CompletionEstimate estimate;
  final Color accentColor;
  final bool compact;

  const CompletionTimeUnitsRow({
    super.key,
    required this.estimate,
    required this.accentColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final boxColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : accentColor.withValues(alpha: 0.07);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : accentColor.withValues(alpha: 0.16);

    final hoursLabel = estimate.hours == 1.0 ? 'Hora' : 'Horas';
    final daysLabel = estimate.days == 1 ? 'Día' : 'Días';
    final monthsLabel = estimate.months == 1 ? 'Mes' : 'Meses';

    return Row(
      children: [
        Expanded(
          child: _UnitBox(
            value: '${estimate.months}',
            label: monthsLabel,
            accentColor: accentColor,
            boxColor: boxColor,
            borderColor: borderColor,
            compact: compact,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _UnitBox(
            value: '${estimate.days}',
            label: daysLabel,
            accentColor: accentColor,
            boxColor: boxColor,
            borderColor: borderColor,
            compact: compact,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _UnitBox(
            value: estimate.formattedHoursValue,
            label: hoursLabel,
            accentColor: accentColor,
            boxColor: boxColor,
            borderColor: borderColor,
            compact: compact,
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

class _UnitBox extends StatelessWidget {
  final String value;
  final String label;
  final Color accentColor;
  final Color boxColor;
  final Color borderColor;
  final bool compact;
  final bool isDark;

  const _UnitBox({
    required this.value,
    required this.label,
    required this.accentColor,
    required this.boxColor,
    required this.borderColor,
    required this.compact,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$value $label',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 8,
          vertical: compact ? 8 : 11,
        ),
        decoration: BoxDecoration(
          color: boxColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: AppTheme.brandFont,
                  fontSize: compact ? 20 : 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  height: 1.05,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: accentColor,
                ),
              ),
            ),
            SizedBox(height: compact ? 2 : 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.brandFont,
                fontSize: compact ? 10.5 : 11.5,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.slateMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
