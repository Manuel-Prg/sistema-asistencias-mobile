import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/scheduled_event.dart';
import '../models/student_schedule.dart';
import 'notifications/attendance_tolerance_scheduler.dart';
import 'notifications/monthly_report_scheduler.dart';
import 'notifications/scheduled_event_notification_scheduler.dart';

export 'notifications/monthly_report_scheduler.dart' show ScheduledReminderItem;

class ReportNotificationService {
  ReportNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _notificationsPrefKey = 'app_push_notifications_enabled';
  static const String _prefFilledMutedMonth = 'report_filled_muted_month';
  static const String _prefUploadedMutedMonth = 'report_uploaded_muted_month';
  static bool _initialized = false;
  static Future<void>? _initFuture;

  static String monthKeyFor(DateTime date) =>
      MonthlyReportScheduler.monthKeyFor(date);

  static bool isMonthMuted(String? savedMonthKey, DateTime targetMonth) =>
      MonthlyReportScheduler.isMonthMuted(savedMonthKey, targetMonth);

  static Future<bool> isReportFilledMutedThisMonth() async {
    final prefs = await SharedPreferences.getInstance();
    return isMonthMuted(prefs.getString(_prefFilledMutedMonth), DateTime.now());
  }

  static Future<bool> isReportUploadedMutedThisMonth() async {
    final prefs = await SharedPreferences.getInstance();
    return isMonthMuted(
      prefs.getString(_prefUploadedMutedMonth),
      DateTime.now(),
    );
  }

  /// Pausa o reactiva los recordatorios de captura de reporte (inicio de mes)
  /// únicamente para el mes en curso. Al cambiar de mes se reactivan solos.
  static Future<void> setReportFilledMutedThisMonth(bool muted) async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    if (muted) {
      await prefs.setString(_prefFilledMutedMonth, monthKeyFor(DateTime.now()));
    } else {
      await prefs.remove(_prefFilledMutedMonth);
    }
    await scheduleMonthlyReportReminders();
  }

  /// Pausa o reactiva los recordatorios de subida de reporte firmado (fin de mes)
  /// únicamente para el mes en curso. Al cambiar de mes se reactivan solos.
  static Future<void> setReportUploadedMutedThisMonth(bool muted) async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    if (muted) {
      await prefs.setString(
        _prefUploadedMutedMonth,
        monthKeyFor(DateTime.now()),
      );
    } else {
      await prefs.remove(_prefUploadedMutedMonth);
    }
    await scheduleMonthlyReportReminders();
  }

  /// Inicializa el motor de notificaciones y la zona horaria de Villahermosa, Tabasco (UTC-6).
  /// Deduplica llamadas concurrentes para permitir inicialización en segundo plano sin bloquear el arranque.
  static Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initFuture ??= _doInitialize();
  }

  static Future<void> _doInitialize() async {
    try {
      tz.initializeTimeZones();
      try {
        final mexicoLocation = tz.getLocation('America/Mexico_City');
        tz.setLocalLocation(mexicoLocation);
      } catch (e) {
        debugPrint(
          'Zona horaria America/Mexico_City no disponible, usando UTC: $e',
        );
      }

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const initSettings = InitializationSettings(android: androidSettings);

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          debugPrint(
            'Notificación de reporte seleccionada: ${response.payload}',
          );
        },
      );

      await Future.wait([
        MonthlyReportScheduler.createNotificationChannel(_plugin),
        AttendanceToleranceScheduler.createNotificationChannel(_plugin),
        ScheduledEventNotificationScheduler.createNotificationChannel(_plugin),
      ]);

      _initialized = true;
      debugPrint('ReportNotificationService inicializado correctamente');
    } catch (e) {
      _initFuture = null;
      debugPrint('Error inicializando ReportNotificationService: $e');
    }
  }

  /// Programa las notificaciones de reporte para el mes actual y el siguiente,
  /// respetando las pausas temporales por mes (captura / subida ya cumplidas).
  static Future<void> scheduleMonthlyReportReminders() async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    await MonthlyReportScheduler.scheduleMonthlyReportReminders(
      _plugin,
      filledMutedMonthKey: prefs.getString(_prefFilledMutedMonth),
      uploadedMutedMonthKey: prefs.getString(_prefUploadedMutedMonth),
    );
  }

  /// Dispara una notificación de prueba específica de Nuty en el dispositivo.
  static Future<void> triggerSpecificTestNotification({
    required bool isStartOfMonth,
    required int index,
  }) async {
    await initialize();
    await MonthlyReportScheduler.triggerSpecificTestNotification(
      _plugin,
      isStartOfMonth: isStartOfMonth,
      index: index,
    );
  }

  /// Envía una notificación instantánea de prueba para verificar en el dispositivo.
  static Future<void> sendTestNotification({
    required bool isStartOfMonth,
  }) async {
    await triggerSpecificTestNotification(
      isStartOfMonth: isStartOfMonth,
      index: 1,
    );
  }

  /// Cancela todas las notificaciones de reportes y alertas de asistencia.
  static Future<void> cancelAllReportReminders() async {
    await initialize();
    await _plugin.cancelAll();
  }

  /// Programa las alertas de tolerancia de entrada (hora de inicio + 15 min)
  /// para los próximos 14 días basándose en el horario configurado del estudiante.
  static Future<void> scheduleEntryToleranceReminders(
    List<StudentSchedule> schedules, {
    bool skipToday = false,
  }) async {
    await initialize();

    final prefs = await SharedPreferences.getInstance();
    final isEnabled = prefs.getBool(_notificationsPrefKey) ?? false;
    if (!isEnabled) {
      await AttendanceToleranceScheduler.cancelAllEntryReminders(_plugin);
      return;
    }

    await AttendanceToleranceScheduler.scheduleToleranceReminders(
      plugin: _plugin,
      schedules: schedules,
      skipToday: skipToday,
    );
  }

  /// Cancela la alerta de tolerancia de entrada de hoy (ej. cuando el alumno ya hizo check-in).
  static Future<void> cancelTodayEntryReminder() async {
    await initialize();
    await AttendanceToleranceScheduler.cancelTodayEntryReminder(_plugin);
  }

  /// Cancela todas las alertas de tolerancia programadas.
  static Future<void> cancelAllEntryReminders() async {
    await initialize();
    await AttendanceToleranceScheduler.cancelAllEntryReminders(_plugin);
  }

  /// Programa los recordatorios (víspera y día del evento) para los eventos
  /// activos agendados por los supervisores. Respeta el interruptor general.
  static Future<void> scheduleEventReminders(
    List<ScheduledEvent> events,
  ) async {
    await initialize();

    final prefs = await SharedPreferences.getInstance();
    final isEnabled = prefs.getBool(_notificationsPrefKey) ?? false;
    if (!isEnabled) {
      await ScheduledEventNotificationScheduler.cancelAllEventReminders(
        _plugin,
      );
      return;
    }

    await ScheduledEventNotificationScheduler.scheduleEventReminders(
      plugin: _plugin,
      events: events,
    );
  }

  /// Muestra una notificación inmediata avisando de un nuevo evento agendado
  /// por un supervisor, si el alumno tiene activadas las notificaciones.
  static Future<void> notifyNewScheduledEvent(ScheduledEvent event) async {
    await initialize();

    final prefs = await SharedPreferences.getInstance();
    final isEnabled = prefs.getBool(_notificationsPrefKey) ?? false;
    if (!isEnabled) return;

    await ScheduledEventNotificationScheduler.showNewEventNotification(
      plugin: _plugin,
      event: event,
    );
  }

  /// Cancela todos los recordatorios programados de eventos agendados.
  static Future<void> cancelAllEventReminders() async {
    await initialize();
    await ScheduledEventNotificationScheduler.cancelAllEventReminders(_plugin);
  }

  /// Dispara una notificación inmediata de prueba de la alerta de tolerancia de 15 min.
  static Future<void> triggerTestToleranceNotification({
    String scheduledStart = '11:00 AM',
  }) async {
    await initialize();
    await AttendanceToleranceScheduler.triggerTestToleranceNotification(
      plugin: _plugin,
      scheduledStart: scheduledStart,
    );
  }

  /// Verifica si Android permite programar alarmas exactas (recordatorios puntuales).
  static Future<bool> canScheduleExactAlarms() async {
    try {
      await initialize();
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin == null) return true;
      return await androidPlugin.canScheduleExactNotifications() ?? true;
    } catch (e) {
      debugPrint('Error verificando permiso de alarmas exactas: $e');
      return false;
    }
  }

  /// Solicita el permiso de alarmas exactas en Android 12+ (abre el ajuste del sistema).
  static Future<bool> requestExactAlarmPermission() async {
    try {
      await initialize();
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin == null) return true;
      return await androidPlugin.requestExactAlarmsPermission() ?? false;
    } catch (e) {
      debugPrint('Error solicitando permiso de alarmas exactas: $e');
      return false;
    }
  }

  /// Retorna la lista de los próximos recordatorios programados para consulta en la app.
  static List<ScheduledReminderItem> getUpcomingReminders() {
    return MonthlyReportScheduler.getUpcomingReminders();
  }
}
