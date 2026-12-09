import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/notification_service.dart';
import '../services/report_notification_service.dart';
import 'schedule_provider.dart';
import 'scheduled_events_provider.dart';

class NotificationState {
  final bool isEnabled;
  final bool isDeviceGranted;
  final bool isChecking;
  final bool? _isReportFilledMutedThisMonth;
  final bool? _isReportUploadedMutedThisMonth;

  const NotificationState({
    this.isEnabled = false,
    this.isDeviceGranted = false,
    this.isChecking = false,
    bool this._isReportFilledMutedThisMonth = false,
    bool this._isReportUploadedMutedThisMonth = false,
  });

  bool get isReportFilledMutedThisMonth =>
      _isReportFilledMutedThisMonth ?? false;
  bool get isReportUploadedMutedThisMonth =>
      _isReportUploadedMutedThisMonth ?? false;

  NotificationState copyWith({
    bool? isEnabled,
    bool? isDeviceGranted,
    bool? isChecking,
    bool? isReportFilledMutedThisMonth,
    bool? isReportUploadedMutedThisMonth,
  }) {
    return NotificationState(
      isEnabled: isEnabled ?? this.isEnabled,
      isDeviceGranted: isDeviceGranted ?? this.isDeviceGranted,
      isChecking: isChecking ?? this.isChecking,
      isReportFilledMutedThisMonth:
          isReportFilledMutedThisMonth ?? this.isReportFilledMutedThisMonth,
      isReportUploadedMutedThisMonth:
          isReportUploadedMutedThisMonth ?? this.isReportUploadedMutedThisMonth,
    );
  }
}

class NotificationNotifier extends Notifier<NotificationState> {
  static const String _prefKey = 'app_push_notifications_enabled';

  @override
  NotificationState build() {
    _init();
    return const NotificationState(isChecking: true);
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedEnabled = prefs.getBool(_prefKey) ?? false;
    final deviceGranted = await NotificationService.areNotificationsEnabled();
    final effectiveEnabled = savedEnabled && deviceGranted;
    final filledMuted =
        await ReportNotificationService.isReportFilledMutedThisMonth();
    final uploadedMuted =
        await ReportNotificationService.isReportUploadedMutedThisMonth();

    state = NotificationState(
      isEnabled: effectiveEnabled,
      isDeviceGranted: deviceGranted,
      isChecking: false,
      isReportFilledMutedThisMonth: filledMuted,
      isReportUploadedMutedThisMonth: uploadedMuted,
    );

    if (effectiveEnabled) {
      await ReportNotificationService.scheduleMonthlyReportReminders();
    }
  }

  /// Pausa o reactiva los avisos de llenado de reporte (inicio de mes) solo para este mes.
  Future<void> setReportFilledMutedThisMonth(bool muted) async {
    await ReportNotificationService.setReportFilledMutedThisMonth(muted);
    state = state.copyWith(isReportFilledMutedThisMonth: muted);
  }

  /// Pausa o reactiva los avisos de subida de reporte firmado (fin de mes) solo para este mes.
  Future<void> setReportUploadedMutedThisMonth(bool muted) async {
    await ReportNotificationService.setReportUploadedMutedThisMonth(muted);
    state = state.copyWith(isReportUploadedMutedThisMonth: muted);
  }

  /// Cambia el estado de activación de notificaciones push
  Future<bool> setNotificationsEnabled(bool enable) async {
    final prefs = await SharedPreferences.getInstance();

    if (!enable) {
      await prefs.setBool(_prefKey, false);
      await ReportNotificationService.cancelAllReportReminders();
      state = state.copyWith(isEnabled: false);
      return true;
    }

    // Si el usuario quiere activarlas, solicitar permiso nativo al sistema operativo
    final granted = await NotificationService.requestNotificationPermission();
    if (granted) {
      await prefs.setBool(_prefKey, true);
      await ReportNotificationService.scheduleMonthlyReportReminders();
      await ref.read(scheduleProvider.notifier).syncToleranceReminders();
      await ref.read(scheduledEventsProvider.notifier).syncEventReminders();
      state = state.copyWith(isEnabled: true, isDeviceGranted: true);
      return true;
    } else {
      // El permiso fue denegado a nivel de sistema
      final stillGranted = await NotificationService.areNotificationsEnabled();
      if (stillGranted) {
        await prefs.setBool(_prefKey, true);
        await ReportNotificationService.scheduleMonthlyReportReminders();
        await ref.read(scheduleProvider.notifier).syncToleranceReminders();
        await ref.read(scheduledEventsProvider.notifier).syncEventReminders();
      }
      state = state.copyWith(
        isEnabled: stillGranted,
        isDeviceGranted: stillGranted,
      );
      return stillGranted;
    }
  }

  Future<void> sendTestReminder({required bool isStartOfMonth}) async {
    await ReportNotificationService.sendTestNotification(
      isStartOfMonth: isStartOfMonth,
    );
  }

  Future<void> sendSpecificTestReminder({
    required bool isStartOfMonth,
    required int index,
  }) async {
    await ReportNotificationService.triggerSpecificTestNotification(
      isStartOfMonth: isStartOfMonth,
      index: index,
    );
  }

  Future<void> sendTestToleranceReminder({
    String scheduledStart = '11:00 AM',
  }) async {
    await ReportNotificationService.triggerTestToleranceNotification(
      scheduledStart: scheduledStart,
    );
  }

  Future<void> openSettings() async {
    await NotificationService.openNotificationSettings();
    // Volver a comprobar el estado tras regresar de ajustes
    final deviceGranted = await NotificationService.areNotificationsEnabled();
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_prefKey) ?? false;
    final effective = saved && deviceGranted;

    if (effective) {
      await ReportNotificationService.scheduleMonthlyReportReminders();
    }

    state = state.copyWith(
      isDeviceGranted: deviceGranted,
      isEnabled: effective,
    );
  }

  Future<void> refreshStatus() async {
    final deviceGranted = await NotificationService.areNotificationsEnabled();
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_prefKey) ?? false;
    final effective = saved && deviceGranted;

    if (effective) {
      await ReportNotificationService.scheduleMonthlyReportReminders();
    }

    state = state.copyWith(
      isDeviceGranted: deviceGranted,
      isEnabled: effective,
    );
  }
}

final notificationProvider =
    NotifierProvider<NotificationNotifier, NotificationState>(() {
      return NotificationNotifier();
    });
