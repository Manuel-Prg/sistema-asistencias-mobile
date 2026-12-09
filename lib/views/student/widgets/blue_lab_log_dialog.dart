import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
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
      barrierColor: Colors.black.withValues(alpha: 0.55),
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 48, 12, bottomInset + 16),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(26),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        tintColor: isDark
            ? const Color(0xFF14161F)
            : Colors.white.withValues(alpha: 0.96),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Indicador superior de arrastre
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Encabezado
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
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.mineralInk,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.room} · $_shiftSubtitle',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: themePrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: isDark ? Colors.white60 : AppColors.slateMuted,
                    ),
                    onPressed: () => Navigator.of(context).pop(null),
                    tooltip: 'Cancelar',
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Selector explícito de turno/horario de paso en el Laboratorio Azul
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedShift != null
                        ? themePrimary.withValues(alpha: 0.45)
                        : (_validationError != null
                              ? AppColors.terracottaRule.withValues(alpha: 0.6)
                              : (isDark
                                    ? Colors.white12
                                    : AppColors.stoneBorder)),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 15,
                          color: themePrimary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '¿En qué turno / horario estuviste?',
                            style: TextStyle(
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
                    const SizedBox(height: 8),
                    Row(
                      children: BlueLabLog.shiftOptions.map((option) {
                        final isSelected = _selectedShift == option.value;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _selectedShift = option.value;
                                  _validationError = null;
                                });
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? themePrimary
                                      : (isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.06,
                                              )
                                            : Colors.white),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? themePrimary
                                        : (isDark
                                              ? Colors.white12
                                              : AppColors.stoneBorder),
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
                                        fontSize: 11.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : (isDark
                                                  ? AppColors.darkTextPrimary
                                                  : AppColors.mineralInk),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      option.timeRange,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w500,
                                        color: isSelected
                                            ? Colors.white.withValues(
                                                alpha: 0.9,
                                              )
                                            : (isDark
                                                  ? AppColors.darkTextSecondary
                                                  : AppColors.slateMuted),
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

              // Instrucción + atajo rápido
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '✓ Realizado  ·  – Turno tarde  ·  ✗ No se hizo',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.slateMuted,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _markAllDone,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Todo ✓',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: themePrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Ítems del formulario (en formato de tarjetas limpias, NO tabla)
              ...BlueLabLog.checklistItems.map((item) {
                final selected = _answers[item.key];
                return _LabChecklistCard(
                  label: item.label,
                  selectedStatus: selected,
                  isDark: isDark,
                  accentColor: themePrimary,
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
                Text(
                  _validationError!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.terracottaRule,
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
                  fontSize: 13,
                  color: isDark ? Colors.white : AppColors.mineralInk,
                ),
                decoration: InputDecoration(
                  labelText: 'Observaciones (opcional)',
                  hintText: 'Ej. Faltó jabón, material en secado, etc.',
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.slateMuted,
                  ),
                  filled: true,
                  fillColor: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.black.withValues(alpha: 0.03),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Botones de acción
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _handleSkip,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Omitir y salir',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _handleSubmit,
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: const Text(
                        'Guardar y salir',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themePrimary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 46),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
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
  final Color accentColor;
  final ValueChanged<BlueLabItemStatus> onSelect;

  const _LabChecklistCard({
    required this.label,
    required this.selectedStatus,
    required this.isDark,
    required this.accentColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selectedStatus != null
              ? _statusColor(selectedStatus!).withValues(alpha: 0.45)
              : (isDark ? Colors.white12 : AppColors.stoneBorder),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.3,
              color: isDark ? AppColors.darkTextPrimary : AppColors.mineralInk,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: BlueLabItemStatus.values.map((status) {
              final isSelected = selectedStatus == status;
              final color = _statusColor(status);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: () => onSelect(status),
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? color
                            : (isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : Colors.white),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? color
                              : (isDark
                                    ? Colors.white12
                                    : AppColors.stoneBorder),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            status.symbol,
                            style: TextStyle(
                              fontSize: 13,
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
                                fontSize: 10.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.slateMuted),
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
