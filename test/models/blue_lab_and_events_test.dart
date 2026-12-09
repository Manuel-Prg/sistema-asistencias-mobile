import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_asistencia_mobile/models/attendance_record.dart';
import 'package:sistema_asistencia_mobile/models/blue_lab_log.dart';
import 'package:sistema_asistencia_mobile/models/scheduled_event.dart';
import 'package:sistema_asistencia_mobile/models/student.dart';
import 'package:sistema_asistencia_mobile/providers/student_provider.dart';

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

    test('shiftOptions ofrece los 3 turnos oficiales y submission conserva el turno elegido', () {
      expect(BlueLabLog.shiftOptions.length, 3);
      expect(
        BlueLabLog.shiftOptions.map((o) => o.value).toList(),
        ['matutino', 'vespertino', 'completo'],
      );

      const submission = BlueLabLogSubmission(
        shift: 'vespertino',
        answers: {'washed_glassware': BlueLabItemStatus.done},
      );
      expect(submission.shift, 'vespertino');
      expect(submission.overallStatus, BlueLabOverallStatus.optimo);
    });
  });

  group('StudentDashboardState.currentDisplayRoom', () {
    final baseStudent = Student(
      id: 'stu-1',
      studentType: 'servicio_social',
      requiredHours: 480,
      assignedRoom: 'Sala 1',
      accumulatedHours: 20,
    );

    AttendanceRecord makeRecord(String id, String room) => AttendanceRecord(
      id: id,
      studentId: 'stu-1',
      checkIn: DateTime(2026, 12, 8, 11, 0),
      shift: 'matutino',
      room: room,
    );

    test('prioriza la sala de la sesión activa si no es evento', () {
      final state = StudentDashboardState(
        student: baseStudent,
        activeRecord: makeRecord('r-active', 'Sala 3'),
        allRecords: [makeRecord('r-old', 'Sala 2')],
      );
      expect(state.currentDisplayRoom, 'Sala 3');
    });

    test('si no hay sesión activa o es evento, toma la última sala elegida en historial', () {
      final state = StudentDashboardState(
        student: baseStudent,
        activeRecord: makeRecord('r-evt', '[EVENTO] Noche de Museos'),
        allRecords: [
          makeRecord('r-evt', '[EVENTO] Noche de Museos'),
          makeRecord('r-adj', 'Ajuste Manual'),
          makeRecord('r-last', 'Marketing'),
        ],
      );
      expect(state.currentDisplayRoom, 'Marketing');
    });

    test('usa assignedRoom del estudiante como respaldo cuando no hay entradas', () {
      final state = StudentDashboardState(student: baseStudent);
      expect(state.currentDisplayRoom, 'Sala 1');

      final emptyState = StudentDashboardState();
      expect(emptyState.currentDisplayRoom, 'Por asignar');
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
