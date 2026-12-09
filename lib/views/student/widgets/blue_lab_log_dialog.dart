import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/blue_lab_log.dart';

/// Formulario interactivo de la Bitácora de uso y limpieza del Laboratorio Azul.
/// Se dispara automáticamente al registrar salida cuando el alumno seleccionó
/// `Sala 1` o `Todas`.
class BlueLabLogDialog extends StatefulWidget {
  final String room;

  const BlueLabLogDialog({
    super.key,
    required this.room,
  });

  /// Abre el formulario y devuelve el [BlueLabLogSubmission] listo para guardar,
  /// o `null` si el usuario canceló la salida.
  static Future<BlueLabLogSubmission?> show(
    BuildContext context, {
    required String room,
  }) {
    return showModalBottomSheet<BlueLabLogSubmission>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.62),
      builder: (_) => BlueLabLogDialog(room: room),
    );
  }

  @override
  State<BlueLabLogDialog> createState() => _BlueLabLogDialogState();
}

class _BlueLabLogDialogState extends State<BlueLabLogDialog> {
  String? _selectedShift;
  final Map<String, BlueLabItemStatus> _answers = {};
  final TextEditingController _observationsController = TextEditingController();
  String? _validationError;

  @override
  void dispose() {
    _observationsController.dispose();
    super.dispose();
  }

  void _markAllDone() {
    HapticFeedback.selectionClick();
    setState(() {
      for (final item in BlueLabLog.checklistItems) {
        _answers[item.key] = BlueLabItemStatus.done;
      }
      if (_selectedShift != null) {
        _validationError = null;
      }
    });
  }

  void _handleSubmit() {
    if (_selectedShift == null) {
      HapticFeedback.heavyImpact();
      setState(
        () => _validationError =
            'Selecciona el turno / horario en el que estuviste en el laboratorio.',
      );
      return;
    }

    if (_answers.isEmpty) {
      HapticFeedback.heavyImpact();
      setState(
        () => _validationError =
            'Marca al menos un punto de la bitácora o usa "Omitir y salir".',
      );
      return;
    }

    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(
      BlueLabLogSubmission(
        shift: _selectedShift!,
        answers: Map<String, BlueLabItemStatus>.from(_answers),
        observations: _observationsController.text.trim(),
        skipped: false,
      ),
    );
  }

  void _handleSkip() {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(
      BlueLabLogSubmission(
        shift: _selectedShift ?? 'no_especificado',
        answers: const {},
        observations: _observationsController.text.trim(),
        skipped: true,
      ),
    );
  }

  String get _shiftSubtitle {
    switch (_selectedShift) {
      case 'matutino':
        return 'Turno Matutino (11:00 - 14:00)';
      case 'vespertino':
        return 'Turno Vespertino (14:00 - 18:00)';
      case 'completo':
        return 'Turno Completo (11:00 - 18:00)';
      default:
        return 'Selecciona tu turno de paso';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themePrimary = Theme.of(context).colorScheme.primary;
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom;
    final maxHeight = media.size.height * 0.90;

    // Superficie sólida/opaca de alto contraste para que el fondo de la app
    // nunca interfiera con la lectura del formulario.
    final sheetBg = isDark ? const Color(0xFF13151D) : const Color(0xFFF6F5F1);
    final cardBg = isDark ? const Color(0xFF1C1F2B) : Colors.white;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.stoneBorder;
    final primaryText = isDark
        ? AppColors.darkTextPrimary
        : AppColors.mineralInk;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.slateMuted;

    return Padding(
      padding: EdgeInsets.fromLTRB(10, 28, 10, bottomInset + 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Material(
          color: sheetBg,
          elevation: 16,
          shadowColor: Colors.black.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.white.withValues(alpha: 0.9),
              width: 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ─── Encabezado fijo ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : Colors.black26,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: themePrimary.withValues(
                              alpha: isDark ? 0.24 : 0.14,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.science_rounded,
                            color: themePrimary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bitácora · Laboratorio Azul',
                                style: TextStyle(
                                  fontFamily: AppTheme.brandFont,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: primaryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${widget.room} · $_shiftSubtitle',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: themePrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: secondaryText,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.black.withValues(alpha: 0.05),
                          ),
                          onPressed: () => Navigator.of(context).pop(null),
                          tooltip: 'Cancelar',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: cardBorder),

              // ─── Cuerpo desplazable ────────────────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Selector de turno/horario
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _selectedShift != null
                                ? themePrimary.withValues(alpha: 0.65)
                                : (_validationError != null
                                      ? AppColors.terracottaRule
                                      : cardBorder),
                            width: _selectedShift != null ? 1.4 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 16,
                                  color: themePrimary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '¿En qué turno / horario estuviste?',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: primaryText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: BlueLabLog.shiftOptions.map((option) {
                                final isSelected =
                                    _selectedShift == option.value;
                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    child: InkWell(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          _selectedShift = option.value;
                                          _validationError = null;
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 9,
                                          horizontal: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? themePrimary
                                              : (isDark
                                                    ? const Color(0xFF262A38)
                                                    : const Color(0xFFF3F4F6)),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? themePrimary
                                                : cardBorder,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              option.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: isSelected
                                                    ? Colors.white
                                                    : primaryText,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              option.timeRange,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: isSelected
                                                    ? Colors.white.withValues(
                                                        alpha: 0.92,
                                                      )
                                                    : secondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Barra de leyenda + atajo rápido "Todo ✓"
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: cardBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '✓ Realizado  ·  – Turno tarde  ·  ✗ No se hizo',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: secondaryText,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: _markAllDone,
                              style: TextButton.styleFrom(
                                backgroundColor: themePrimary.withValues(
                                  alpha: isDark ? 0.22 : 0.12,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: Text(
                                'Todo ✓',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: themePrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Ítems del formulario
                      ...BlueLabLog.checklistItems.map((item) {
                        final selected = _answers[item.key];
                        return _LabChecklistCard(
                          label: item.label,
                          selectedStatus: selected,
                          isDark: isDark,
                          cardBg: cardBg,
                          cardBorder: cardBorder,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
                          onSelect: (status) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _answers[item.key] = status;
                              if (_selectedShift != null) {
                                _validationError = null;
                              }
                            });
                          },
                        );
                      }),

                      if (_validationError != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.terracottaRule.withValues(
                              alpha: isDark ? 0.20 : 0.10,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.terracottaRule.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 16,
                                color: AppColors.terracottaRule,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _validationError!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.terracottaRule,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 10),

                      // Campo de observaciones opcional
                      TextField(
                        controller: _observationsController,
                        maxLines: 2,
                        textInputAction: TextInputAction.done,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: primaryText,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Observaciones (opcional)',
                          hintText: 'Ej. Faltó jabón, material en secado, etc.',
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: secondaryText,
                          ),
                          hintStyle: TextStyle(
                            fontSize: 12.5,
                            color: secondaryText.withValues(alpha: 0.72),
                          ),
                          filled: true,
                          fillColor: cardBg,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: cardBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: themePrimary,
                              width: 1.6,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ─── Pie fijo con botones de acción ────────────────────────────
              Divider(height: 1, color: cardBorder),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: OutlinedButton(
                        onPressed: _handleSkip,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: cardBg,
                          foregroundColor: primaryText,
                          side: BorderSide(color: cardBorder, width: 1.2),
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Omitir y salir',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 6,
                      child: ElevatedButton.icon(
                        onPressed: _handleSubmit,
                        icon: const Icon(Icons.check_circle_rounded, size: 18),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Guardar y salir',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: themePrimary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabChecklistCard extends StatelessWidget {
  final String label;
  final BlueLabItemStatus? selectedStatus;
  final bool isDark;
  final Color cardBg;
  final Color cardBorder;
  final Color primaryText;
  final Color secondaryText;
  final ValueChanged<BlueLabItemStatus> onSelect;

  const _LabChecklistCard({
    required this.label,
    required this.selectedStatus,
    required this.isDark,
    required this.cardBg,
    required this.cardBorder,
    required this.primaryText,
    required this.secondaryText,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final activeBorderColor = selectedStatus != null
        ? _statusColor(selectedStatus!).withValues(alpha: 0.65)
        : cardBorder;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: activeBorderColor,
          width: selectedStatus != null ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              height: 1.35,
              color: primaryText,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: BlueLabItemStatus.values.map((status) {
              final isSelected = selectedStatus == status;
              final color = _statusColor(status);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: () => onSelect(status),
                    borderRadius: BorderRadius.circular(11),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? color
                            : (isDark
                                  ? const Color(0xFF262A38)
                                  : const Color(0xFFF3F4F6)),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isSelected ? color : cardBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            status.symbol,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: isSelected ? Colors.white : color,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              status.shortLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isSelected ? Colors.white : primaryText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _statusColor(BlueLabItemStatus status) {
    switch (status) {
      case BlueLabItemStatus.done:
        return AppColors.statusOnTime;
      case BlueLabItemStatus.pendingAfternoon:
        return AppColors.amberTolerance;
      case BlueLabItemStatus.notDone:
        return AppColors.terracottaRule;
    }
  }
}
