import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../models/attendance_record.dart';
import '../../../models/blue_lab_log.dart';
import '../../../providers/glass_settings_provider.dart';
import '../../../providers/student_provider.dart';
import 'blue_lab_log_dialog.dart';
import 'check_in/active_session_section.dart';
import 'check_in/check_in_form_section.dart';
import 'early_departure_dialog.dart';

class CheckInOutCard extends ConsumerStatefulWidget {
  final AttendanceRecord? activeRecord;
  final bool isLoading;
  final Function(String room, String shift) onCheckIn;
  final void Function(
    String? earlyDepartureReason, {
    BlueLabLogSubmission? blueLabSubmission,
  })
  onCheckOut;

  const CheckInOutCard({
    super.key,
    required this.activeRecord,
    required this.isLoading,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  @override
  ConsumerState<CheckInOutCard> createState() => _CheckInOutCardState();
}

class _CheckInOutCardState extends ConsumerState<CheckInOutCard>
    with WidgetsBindingObserver {
  String _selectedRoom = AppConstants.rooms.first;
  bool _hasManuallySelectedRoom = false;
  String _selectedShift = AppConstants.shiftMatutino;
  Timer? _timer;
  bool _isAppResumed = true;
  bool _isTickerActive = true;
  final ValueNotifier<Duration> _elapsedNotifier = ValueNotifier<Duration>(
    Duration.zero,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pausa el temporizador cuando el tab de Inicio queda oculto en IndexedStack
    // (TickerMode solo detiene Tickers, no Timer.periodic).
    final active = TickerMode.valuesOf(context).enabled;
    if (_isTickerActive != active) {
      _isTickerActive = active;
      _syncTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed != resumed) {
      _isAppResumed = resumed;
      _syncTimer();
    }
  }

  @override
  void didUpdateWidget(covariant CheckInOutCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeRecord?.id != oldWidget.activeRecord?.id) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    if (widget.activeRecord != null && _isAppResumed && _isTickerActive) {
      _updateElapsed();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _updateElapsed();
      });
    }
  }

  void _updateElapsed() {
    if (widget.activeRecord == null) return;
    final now = DateTime.now().toUtc();
    final checkIn = widget.activeRecord!.checkIn.toUtc();
    final diff = now.difference(checkIn);
    _elapsedNotifier.value = diff.isNegative ? Duration.zero : diff;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _elapsedNotifier.dispose();
    super.dispose();
  }

  Future<void> _continueCheckOutWithOptionalLabLog(
    String? earlyDepartureReason,
  ) async {
    final active = widget.activeRecord;
    if (active != null && BlueLabLog.requiresLabLog(active.room)) {
      final submission = await BlueLabLogDialog.show(
        context,
        room: active.room,
      );
      if (submission == null || !mounted) return;
      widget.onCheckOut(earlyDepartureReason, blueLabSubmission: submission);
    } else {
      widget.onCheckOut(earlyDepartureReason);
    }
  }

  Future<void> _handleCheckOut() async {
    final now = DateTime.now().toUtc();
    final checkIn = widget.activeRecord?.checkIn.toUtc() ?? now;
    final diff = now.difference(checkIn);
    final hoursWorked =
        (diff.isNegative ? 0 : diff.inMilliseconds) / (1000 * 60 * 60);

    String? earlyReason;
    if (hoursWorked < AppConstants.minShiftHours) {
      earlyReason = await EarlyDepartureDialog.show(
        context,
        hoursWorked: hoursWorked,
      );
      if (earlyReason == null || !mounted) return;
    }

    await _continueCheckOutWithOptionalLabLog(earlyReason);
  }

  @override
  Widget build(BuildContext context) {
    final hasActive = widget.activeRecord != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final themePrimary = scheme.primary;
    final isMaterial3 = ref.watch(
      glassSettingsProvider.select((s) => s.isMaterial3),
    );
    final syncedRoom = ref.watch(
      studentProvider.select((s) => s.currentDisplayRoom),
    );
    final effectiveSelectedRoom =
        (!_hasManuallySelectedRoom && AppConstants.rooms.contains(syncedRoom))
        ? syncedRoom
        : _selectedRoom;

    return GlassSurface(
      tintColor: isMaterial3
          ? null
          : (isDark ? const Color(0xFF141418) : themePrimary),
      borderRadius: BorderRadius.circular(isMaterial3 ? 26 : 20),
      padding: const EdgeInsets.all(22),
      enableRefraction: !isMaterial3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (isMaterial3)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: hasActive
                        ? AppColors.statusOnTime.withValues(
                            alpha: isDark ? 0.22 : 0.14,
                          )
                        : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: hasActive
                              ? AppColors.statusOnTime
                              : themePrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        hasActive
                            ? 'SESIÓN EN CURSO'
                            : 'REGISTRO DE ASISTENCIA',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: hasActive
                              ? AppColors.statusOnTime
                              : scheme.onPrimaryContainer,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: hasActive
                        ? (isDark ? Colors.white : themePrimary)
                        : (isDark
                              ? Colors.white54
                              : themePrimary.withValues(alpha: 0.5)),
                    shape: BoxShape.circle,
                    boxShadow: hasActive
                        ? [
                            BoxShadow(
                              color: (isDark ? Colors.white : themePrimary)
                                  .withValues(alpha: 0.6),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    hasActive ? 'SESIÓN EN CURSO' : 'REGISTRO DE ASISTENCIA',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.mineralInk,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          if (!hasActive)
            CheckInFormSection(
              selectedRoom: effectiveSelectedRoom,
              selectedShift: _selectedShift,
              isLoading: widget.isLoading,
              isMaterial3: isMaterial3,
              onRoomChanged: (room) => setState(() {
                _selectedRoom = room;
                _hasManuallySelectedRoom = true;
              }),
              onShiftChanged: (shift) => setState(() => _selectedShift = shift),
              onSubmit: () =>
                  widget.onCheckIn(effectiveSelectedRoom, _selectedShift),
            )
          else
            ActiveSessionSection(
              record: widget.activeRecord!,
              elapsedNotifier: _elapsedNotifier,
              isLoading: widget.isLoading,
              onCheckOut: _handleCheckOut,
            ),
        ],
      ),
    );
  }
}
