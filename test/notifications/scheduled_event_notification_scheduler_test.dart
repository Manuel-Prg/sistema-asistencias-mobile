import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_asistencia_mobile/models/scheduled_event.dart';
import 'package:sistema_asistencia_mobile/services/notifications/scheduled_event_notification_scheduler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  late tz.Location mexicoCity;

  setUpAll(() {
    tz.initializeTimeZones();
    mexicoCity = tz.getLocation('America/Mexico_City');
    tz.setLocalLocation(mexicoCity);
  });

  ScheduledEvent makeEvent({
    String id = 'evt-1',
    String title = 'Taller del Agua',
    required DateTime date,
    String? startTime,
    String? endTime,
    String? location = 'Sala Azul',
    bool isDoubleHours = true,
    bool isActive = true,
  }) {
    return ScheduledEvent(
      id: id,
      title: title,
      eventDate: date,
      startTime: startTime,
      endTime: endTime,
      location: location,
      isDoubleHours: isDoubleHours,
      isActive: isActive,
    );
  }

  group('ScheduledEventNotificationScheduler.computeEventReminders', () {
    test('schedules both day-before (18:00) and event-day (1h before) when scheduled days ahead', () {
      final now = tz.TZDateTime(mexicoCity, 2026, 12, 6, 10, 0);
      final event = makeEvent(
        date: DateTime(2026, 12, 9),
        startTime: '14:00:00',
        endTime: '17:00:00',
      );

      final items = ScheduledEventNotificationScheduler.computeEventReminders(
        events: [event],
        now: now,
      );

      expect(items.length, 2);

      final eve = items.firstWhere((i) => i.isDayBefore);
      final day = items.firstWhere((i) => !i.isDayBefore);

      expect(eve.scheduledDate, tz.TZDateTime(mexicoCity, 2026, 12, 8, 18, 0));
      expect(day.scheduledDate, tz.TZDateTime(mexicoCity, 2026, 12, 9, 13, 0));
      expect(eve.title, contains('Taller del Agua'));
      expect(day.title, contains('Taller del Agua'));
    });

    test('schedules day-before (today 18:00) and event-day when scheduled 1 day ahead in the morning', () {
      final now = tz.TZDateTime(mexicoCity, 2026, 12, 6, 11, 0);
      final event = makeEvent(
        date: DateTime(2026, 12, 7),
        startTime: '10:00',
      );

      final items = ScheduledEventNotificationScheduler.computeEventReminders(
        events: [event],
        now: now,
      );

      expect(items.length, 2);
      expect(
        items.firstWhere((i) => i.isDayBefore).scheduledDate,
        tz.TZDateTime(mexicoCity, 2026, 12, 6, 18, 0),
      );
      expect(
        items.firstWhere((i) => !i.isDayBefore).scheduledDate,
        tz.TZDateTime(mexicoCity, 2026, 12, 7, 9, 0),
      );
    });

    test('schedules same-day reminder 1h before when created on the same day', () {
      final now = tz.TZDateTime(mexicoCity, 2026, 12, 6, 10, 0);
      final event = makeEvent(
        date: DateTime(2026, 12, 6),
        startTime: '16:00',
      );

      final items = ScheduledEventNotificationScheduler.computeEventReminders(
        events: [event],
        now: now,
      );

      expect(items.length, 1);
      expect(items.first.isDayBefore, isFalse);
      expect(
        items.first.scheduledDate,
        tz.TZDateTime(mexicoCity, 2026, 12, 6, 15, 0),
      );
    });

    test('falls back to 15 min before when created same day less than 1h before start', () {
      final now = tz.TZDateTime(mexicoCity, 2026, 12, 6, 15, 20);
      final event = makeEvent(
        date: DateTime(2026, 12, 6),
        startTime: '16:00',
      );

      final items = ScheduledEventNotificationScheduler.computeEventReminders(
        events: [event],
        now: now,
      );

      expect(items.length, 1);
      expect(
        items.first.scheduledDate,
        tz.TZDateTime(mexicoCity, 2026, 12, 6, 15, 45),
      );
    });

    test('uses 08:30 AM on event day when no startTime is specified', () {
      final now = tz.TZDateTime(mexicoCity, 2026, 12, 6, 7, 0);
      final event = makeEvent(
        date: DateTime(2026, 12, 6),
        startTime: null,
      );

      final items = ScheduledEventNotificationScheduler.computeEventReminders(
        events: [event],
        now: now,
      );

      expect(items.length, 1);
      expect(
        items.first.scheduledDate,
        tz.TZDateTime(mexicoCity, 2026, 12, 6, 8, 30),
      );
    });

    test('ignores inactive and past events', () {
      final now = tz.TZDateTime(mexicoCity, 2026, 12, 6, 10, 0);
      final items = ScheduledEventNotificationScheduler.computeEventReminders(
        events: [
          makeEvent(id: 'past', date: DateTime(2026, 12, 5), startTime: '11:00'),
          makeEvent(
            id: 'inactive',
            date: DateTime(2026, 12, 8),
            startTime: '11:00',
            isActive: false,
          ),
          makeEvent(
            id: 'already-started',
            date: DateTime(2026, 12, 6),
            startTime: '09:00',
          ),
        ],
        now: now,
      );

      expect(items, isEmpty);
    });
  });
}
