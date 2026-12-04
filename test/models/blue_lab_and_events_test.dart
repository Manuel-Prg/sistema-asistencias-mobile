import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_asistencia_mobile/models/blue_lab_log.dart';
import 'package:sistema_asistencia_mobile/models/scheduled_event.dart';

void main() {
  group('BlueLabLog', () {
    test('requiresLabLog solo se activa para Sala 1 y Todas', () {
      expect(BlueLabLog.requiresLabLog('Sala 1'), isTrue);
      expect(BlueLabLog.requiresLabLog('sala 1'), isTrue);
      expect(BlueLabLog.requiresLabLog('Todas'), isTrue);
      expect(BlueLabLog.requiresLabLog('Sala 2'), isFalse);
      expect(BlueLabLog.requiresLabLog('Marketing'), isFalse);
      expect(BlueLabLog.requiresLabLog(null), isFalse);
    });

    test('computeOverallStatus clasifica optimo, pendiente, sucio y sin_reporte', () {
      expect(
        BlueLabLog.computeOverallStatus(const {}, skipped: true),
        BlueLabOverallStatus.sinReporte,
      );
      expect(
        BlueLabLog.computeOverallStatus(const {
          'washed_glassware': BlueLabItemStatus.done,
          'clay_drying': BlueLabItemStatus.done,
        }),
        BlueLabOverallStatus.optimo,
      );
      expect(
        BlueLabLog.computeOverallStatus(const {
          'washed_glassware': BlueLabItemStatus.done,
          'oil_funnel': BlueLabItemStatus.pendingAfternoon,
        }),
        BlueLabOverallStatus.pendiente,
      );
      expect(
        BlueLabLog.computeOverallStatus(const {
          'washed_glassware': BlueLabItemStatus.done,
          'ink_strips': BlueLabItemStatus.notDone,
        }),
        BlueLabOverallStatus.sucio,
      );
    });
  });

  group('ScheduledEvent', () {
    test('fromJson parsea fecha, horario y campos opcionales correctamente', () {
      final event = ScheduledEvent.fromJson({
        'id': 'evt-1',
        'title': 'Noche de Museos',
        'description': 'Recorrido nocturno especial',
        'event_date': '2026-12-15',
        'start_time': '17:00:00',
        'end_time': '21:00:00',
        'location': 'Casa Universitaria del Agua',
        'category': 'especial',
        'is_double_hours': true,
        'is_active': true,
      });

      expect(event.id, 'evt-1');
      expect(event.title, 'Noche de Museos');
      expect(event.dateKey, '2026-12-15');
      expect(event.formattedTimeRange, '17:00 - 21:00');
      expect(event.isDoubleHours, isTrue);
    });
  });
}
