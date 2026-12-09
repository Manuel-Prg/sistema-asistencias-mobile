import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../models/scheduled_event.dart';

class ScheduledEventReminderItem {
  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final String payload;
  final bool isDayBefore;

  const ScheduledEventReminderItem({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.payload,
    required this.isDayBefore,
  });
}

/// Programador de notificaciones para eventos agendados por supervisores:
/// - Aviso inmediato cuando se agrega un nuevo evento al calendario.
/// - Recordatorio un día antes (18:00) si se agenda con anticipación.
/// - Recordatorio el mismo día del evento (1h antes de la hora de inicio, o
///   08:30 AM si no tiene hora; con ajuste automático si se agenda el mismo día).
class ScheduledEventNotificationScheduler {
  ScheduledEventNotificationScheduler._();

  static const String channelId = 'scheduled_events_channel';
  static const String channelName = 'Eventos y Actividades CUA';
  static const String channelDesc =
      'Avisos cuando los supervisores agendan un nuevo evento y recordatorios el día de la actividad.';

  static const int _newEventMinId = 40000;
  static const int _eventDayMinId = 45000;
  static const int _dayBeforeMinId = 50000;
  static const int _maxId = 54999;
  static const int _idSpan = 5000;

  static const List<String> _monthsShort = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  static Future<void> createNotificationChannel(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    final androidPlugin = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return;

    const channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDesc,
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );

    await androidPlugin.createNotificationChannel(channel);
  }

  /// Calcula todos los recordatorios futuros (víspera y día del evento)
  /// para una lista de eventos activos en la zona horaria oficial (`now.location`).
  static List<ScheduledEventReminderItem> computeEventReminders({
    required List<ScheduledEvent> events,
    required tz.TZDateTime now,
  }) {
    if (events.isEmpty) return const [];

    final today = tz.TZDateTime(now.location, now.year, now.month, now.day);
    final items = <ScheduledEventReminderItem>[];

    for (final event in events) {
      if (!event.isActive) continue;

      final eventDayMidnight = tz.TZDateTime(
        now.location,
        event.eventDate.year,
        event.eventDate.month,
        event.eventDate.day,
      );

      // Ignorar eventos de días pasados
      if (eventDayMidnight.isBefore(today)) continue;

      final detailsText = _buildDetailsSnippet(event);
      final doubleTag = event.isDoubleHours ? ' · Horas dobles (2x)' : '';

      // 1. Recordatorio un día antes a las 18:00 (si aún es futuro)
      final dayBefore = eventDayMidnight.subtract(const Duration(days: 1));
      final eveDateTime = tz.TZDateTime(
        now.location,
        dayBefore.year,
        dayBefore.month,
        dayBefore.day,
        18,
        0,
      );

      if (eveDateTime.isAfter(now)) {
        items.add(
          ScheduledEventReminderItem(
            id: _idFor(event.id, _dayBeforeMinId),
            title: '📆 Mañana hay evento: ${event.title}',
            body:
                'Recuerda que mañana tienes esta actividad$detailsText$doubleTag. ¡No faltes!',
            scheduledDate: eveDateTime,
            payload: 'scheduled_event_eve_${event.id}',
            isDayBefore: true,
          ),
        );
      }

      // 2. Recordatorio el mismo día del evento
      final sameDayTime = _computeSameDayReminderTime(
        event: event,
        eventDayMidnight: eventDayMidnight,
        now: now,
      );

      if (sameDayTime != null && sameDayTime.isAfter(now)) {
        items.add(
          ScheduledEventReminderItem(
            id: _idFor(event.id, _eventDayMinId),
            title: '🔔 ¡Hoy es el evento! ${event.title}',
            body:
                'Tu actividad programada es hoy$detailsText$doubleTag. Prepárate para registrar tu asistencia.',
            scheduledDate: sameDayTime,
            payload: 'scheduled_event_day_${event.id}',
            isDayBefore: false,
          ),
        );
      }
    }

    return items;
  }

  static tz.TZDateTime? _computeSameDayReminderTime({
    required ScheduledEvent event,
    required tz.TZDateTime eventDayMidnight,
    required tz.TZDateTime now,
  }) {
    final parsedStart = _parseTime(event.startTime);

    if (parsedStart != null) {
      final (hour, minute) = parsedStart;
      final eventStart = tz.TZDateTime(
        now.location,
        eventDayMidnight.year,
        eventDayMidnight.month,
        eventDayMidnight.day,
        hour,
        minute,
      );

      // Si el evento ya comenzó, no programar recordatorio
      if (!eventStart.isAfter(now)) return null;

      // Ideal: 1 hora antes de iniciar
      final oneHourBefore = eventStart.subtract(const Duration(hours: 1));
      if (oneHourBefore.isAfter(now)) return oneHourBefore;

      // Si se agendó el mismo día con menos de 1h de anticipación: 15 min antes
      final fifteenMinBefore = eventStart.subtract(const Duration(minutes: 15));
      if (fifteenMinBefore.isAfter(now)) return fifteenMinBefore;

      // Si falta menos de 15 min para iniciar, avisar en 1 minuto si aún no inicia
      final soon = now.add(const Duration(minutes: 1));
      return soon.isBefore(eventStart) ? soon : null;
    }

    // Sin hora específica: recordar a las 08:30 AM del día del evento
    final morningReminder = tz.TZDateTime(
      now.location,
      eventDayMidnight.year,
      eventDayMidnight.month,
      eventDayMidnight.day,
      8,
      30,
    );
    if (morningReminder.isAfter(now)) return morningReminder;

    return null;
  }

  /// Muestra una notificación inmediata avisando que los supervisores
  /// agregaron un nuevo evento al calendario.
  static Future<void> showNewEventNotification({
    required FlutterLocalNotificationsPlugin plugin,
    required ScheduledEvent event,
  }) async {
    try {
      final dateLabel = _formatDateLabel(event.eventDate);
      final detailsText = _buildDetailsSnippet(event);
      final doubleTag = event.isDoubleHours ? ' · Horas dobles (2x)' : '';

      await plugin.show(
        id: _idFor(event.id, _newEventMinId),
        title: '📅 Nuevo evento: ${event.title}',
        body:
            'Agendado para el $dateLabel$detailsText$doubleTag. Consúltalo en la pestaña de Eventos.',
        notificationDetails: _buildDetails(importance: Importance.max),
        payload: 'scheduled_event_new_${event.id}',
      );
    } catch (e) {
      debugPrint('Error mostrando notificación de nuevo evento ${event.id}: $e');
    }
  }

  /// Reemplaza todos los recordatorios programados de eventos por la lista actual.
  static Future<void> scheduleEventReminders({
    required FlutterLocalNotificationsPlugin plugin,
    required List<ScheduledEvent> events,
  }) async {
    await cancelAllEventReminders(plugin);

    final now = tz.TZDateTime.now(tz.local);
    final items = computeEventReminders(events: events, now: now);
    if (items.isEmpty) return;

    final details = _buildDetails();

    for (final item in items) {
      try {
        try {
          await plugin.zonedSchedule(
            id: item.id,
            title: item.title,
            body: item.body,
            scheduledDate: item.scheduledDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            payload: item.payload,
          );
        } catch (_) {
          await plugin.zonedSchedule(
            id: item.id,
            title: item.title,
            body: item.body,
            scheduledDate: item.scheduledDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: item.payload,
          );
        }
      } catch (e) {
        debugPrint('Error programando recordatorio de evento ${item.id}: $e');
      }
    }
  }

  /// Cancela todos los recordatorios pendientes de eventos agendados.
  static Future<void> cancelAllEventReminders(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    try {
      final pending = await plugin.pendingNotificationRequests();
      for (final req in pending) {
        final isEventId = req.id >= _eventDayMinId && req.id <= _maxId;
        final isEventPayload =
            req.payload?.startsWith('scheduled_event_') ?? false;
        if (isEventId || isEventPayload) {
          await plugin.cancel(id: req.id);
        }
      }
    } catch (e) {
      debugPrint('Error cancelando recordatorios de eventos: $e');
    }
  }

  static NotificationDetails _buildDetails({
    Importance importance = Importance.high,
  }) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      importance: importance,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
    );
    return NotificationDetails(android: androidDetails);
  }

  static String _buildDetailsSnippet(ScheduledEvent event) {
    final parts = <String>[];
    final range = event.formattedTimeRange;
    if (range != null && range.isNotEmpty) {
      parts.add(range);
    }
    if (event.location != null && event.location!.isNotEmpty) {
      parts.add(event.location!);
    }
    if (parts.isEmpty) return '';
    return ' (${parts.join(' · ')})';
  }

  static String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);

    if (target == today) return 'hoy';
    if (target == today.add(const Duration(days: 1))) return 'mañana';
    final month = _monthsShort[(date.month - 1).clamp(0, 11)];
    return '${date.day} de $month';
  }

  static (int, int)? _parseTime(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final parts = trimmed.split(':');
    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;

    return (hour, minute);
  }

  /// Hash determinista FNV-1a (32-bit) para evitar colisiones de IDs entre eventos
  /// sin depender de `String.hashCode` (que varía entre ejecuciones).
  static int _idFor(String eventId, int baseOffset) {
    var hash = 0x811c9dc5;
    for (final unit in eventId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return baseOffset + (hash % _idSpan);
  }
}
