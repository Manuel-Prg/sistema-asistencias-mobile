import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_asistencia_mobile/models/attendance_record.dart';
import 'package:sistema_asistencia_mobile/models/completion_estimate.dart';
import 'package:sistema_asistencia_mobile/models/student.dart';
import 'package:sistema_asistencia_mobile/models/student_schedule.dart';
import 'package:sistema_asistencia_mobile/services/completion_estimate_service.dart';

void main() {
  Student buildStudent({
    String studentType = 'servicio_social',
    double requiredHours = 480.0,
    double accumulatedHours = 0.0,
    String? status = 'active',
  }) {
    return Student(
      id: 'student-1',
      studentType: studentType,
      requiredHours: requiredHours,
      assignedRoom: 'Sala 1',
      accumulatedHours: accumulatedHours,
      status: status,
    );
  }

  StudentSchedule buildSchedule({
    required int dayOfWeek,
    String startTime = '11:00',
    String endTime = '15:00',
    bool isActive = true,
  }) {
    return StudentSchedule(
      id: 'sch-$dayOfWeek',
      studentId: 'student-1',
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      endTime: endTime,
      isActive: isActive,
    );
  }

  AttendanceRecord buildAttendance({
    required String id,
    required DateTime checkIn,
    double hoursWorked = 4.0,
    String room = 'Sala 1',
    String? earlyDepartureReason,
  }) {
    return AttendanceRecord(
      id: id,
      studentId: 'student-1',
      checkIn: checkIn,
      checkOut: checkIn.add(Duration(minutes: (hoursWorked * 60).round())),
      shift: 'matutino',
      room: room,
      hoursWorked: hoursWorked,
      earlyDepartureReason: earlyDepartureReason,
    );
  }

  group('ProgramRequirement', () {
    test('resuelve etiquetas y horas de respaldo por tipo de programa', () {
      final ss = ProgramRequirement.fromStudentType('servicio_social');
      final pr = ProgramRequirement.fromStudentType('practicas');
      final cd = ProgramRequirement.fromStudentType('convenio_dual');

      expect(ss.label, 'Servicio Social');
      expect(ss.defaultRequiredHours, 480.0);

      expect(pr.label, 'Prácticas Profesionales');
      expect(pr.defaultRequiredHours, 240.0);

      expect(cd.label, 'Convenio Dual');
      expect(cd.defaultRequiredHours, 480.0);
    });
  });

  group('CompletionEstimateService.calculate', () {
    test('retorna completado (0 meses, 0 días, 0 horas) si ya cumplió la meta', () {
      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(
          studentType: 'practicas',
          requiredHours: 240.0,
          accumulatedHours: 245.0,
          status: 'completed',
        ),
        schedules: [buildSchedule(dayOfWeek: 1)],
        attendanceRecords: const [],
        now: DateTime(2026, 6, 2, 10, 0),
      );

      expect(estimate.source, EstimationSource.completed);
      expect(estimate.isCompleted, isTrue);
      expect(estimate.months, 0);
      expect(estimate.days, 0);
      expect(estimate.hours, 0.0);
      expect(estimate.remainingHours, 0.0);
      expect(estimate.programLabel, 'Prácticas Profesionales');
    });

    test('usa horas de respaldo del programa cuando requiredHours es 0', () {
      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(
          studentType: 'practicas',
          requiredHours: 0.0,
          accumulatedHours: 40.0,
        ),
        schedules: [
          buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
        ],
        attendanceRecords: const [],
        now: DateTime(2026, 6, 2, 9, 0),
      );

      expect(estimate.requiredHours, 240.0);
      expect(estimate.remainingHours, 200.0);
      expect(estimate.programLabel, 'Prácticas Profesionales');
    });

    test('calcula meses, días y horas exactos con horario puro sin historial', () {
      // Martes 2 de junio de 2026 a las 09:00 AM (antes del turno)
      // Faltan 10 horas. Horario: Martes 4h (day=1) y Jueves 4h (day=3).
      // Sesiones: Mar 2 Jun (4h), Jue 4 Jun (4h), Mar 9 Jun (2h).
      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(
          studentType: 'convenio_dual',
          requiredHours: 100.0,
          accumulatedHours: 90.0,
        ),
        schedules: [
          buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '15:00'),
        ],
        attendanceRecords: const [],
        now: DateTime(2026, 6, 2, 9, 0),
      );

      expect(estimate.source, EstimationSource.scheduleOnly);
      expect(estimate.programLabel, 'Convenio Dual');
      expect(estimate.months, 0);
      expect(estimate.days, 7);
      expect(estimate.hours, 2.0);
      expect(estimate.estimatedRemainingSessions, 3);
      expect(estimate.estimatedCompletionDate, DateTime(2026, 6, 9));
      expect(estimate.formattedDuration, '7 días y 2 horas');
    });

    test('omite días festivos oficiales en la simulación del calendario', () {
      // Martes 15 de septiembre de 2026 a las 09:00 AM.
      // Miércoles 16 de septiembre es Día de la Independencia (feriado oficial).
      // Faltan 8 horas. Horario: Martes 4h (day=1), Miércoles 4h (day=2), Jueves 4h (day=3).
      // Mar 15 Sep (4h), Mié 16 Sep (omitido por feriado), Jue 17 Sep (4h).
      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(requiredHours: 480.0, accumulatedHours: 472.0),
        schedules: [
          buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 2, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '15:00'),
        ],
        attendanceRecords: const [],
        excludeMexicanHolidays: true,
        now: DateTime(2026, 9, 15, 9, 0),
      );

      expect(estimate.holidaysSkipped, 1);
      expect(estimate.estimatedCompletionDate, DateTime(2026, 9, 17));
      expect(estimate.months, 0);
      expect(estimate.days, 2);
      expect(estimate.hours, 4.0);
    });

    test('inicia desde mañana si el alumno ya registró asistencia completa hoy', () {
      // Martes 2 de junio de 2026 a las 13:00, ya hizo check-out hoy.
      // Faltan 4 horas. Horario: Martes 4h (day=1), Jueves 4h (day=3).
      // Debe terminar el Jueves 4 de junio (en 2 días), no hoy.
      final now = DateTime(2026, 6, 2, 13, 0);
      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(requiredHours: 480.0, accumulatedHours: 476.0),
        schedules: [
          buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '15:00'),
        ],
        attendanceRecords: [
          buildAttendance(
            id: 'today-1',
            checkIn: DateTime(2026, 6, 2, 9, 0),
            hoursWorked: 3.0,
          ),
        ],
        now: now,
      );

      expect(estimate.estimatedCompletionDate, DateTime(2026, 6, 4));
      expect(estimate.days, 2);
      expect(estimate.hours, 4.0);
    });

    test('ajusta el ritmo cuando el historial muestra sesiones más cortas que el horario', () {
      // Horario pactado: Martes y Jueves de 11:00 a 15:00 (4h cada día = 8h/sem).
      // Historial: 6 sesiones recientes de solo 3h cada una (75% de duración pactada).
      final now = DateTime(2026, 7, 1, 9, 0); // Miércoles
      final schedules = [
        buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
        buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '15:00'),
      ];
      final history = [
        buildAttendance(id: '1', checkIn: DateTime(2026, 6, 9, 11, 0), hoursWorked: 3.0),
        buildAttendance(id: '2', checkIn: DateTime(2026, 6, 11, 11, 0), hoursWorked: 3.0),
        buildAttendance(id: '3', checkIn: DateTime(2026, 6, 16, 11, 0), hoursWorked: 3.0),
        buildAttendance(id: '4', checkIn: DateTime(2026, 6, 18, 11, 0), hoursWorked: 3.0),
        buildAttendance(id: '5', checkIn: DateTime(2026, 6, 23, 11, 0), hoursWorked: 3.0),
        buildAttendance(id: '6', checkIn: DateTime(2026, 6, 25, 11, 0), hoursWorked: 3.0),
      ];

      final student = buildStudent(requiredHours: 480.0, accumulatedHours: 420.0);

      final withHistory = CompletionEstimateService.calculate(
        student: student,
        schedules: schedules,
        attendanceRecords: history,
        now: now,
      );

      final withoutHistory = CompletionEstimateService.calculate(
        student: student,
        schedules: schedules,
        attendanceRecords: const [],
        now: now,
      );

      expect(withHistory.source, EstimationSource.scheduleAndHistory);
      expect(withHistory.paceMultiplier, lessThan(1.0));
      expect(withHistory.effectiveWeeklyHours, lessThan(withHistory.scheduledWeeklyHours));
      expect(
        withHistory.estimatedCompletionDate!.isAfter(
          withoutHistory.estimatedCompletionDate!,
        ),
        isTrue,
      );
      expect(withHistory.historicalAverageSessionHours, closeTo(3.0, 0.01));
    });

    test('agregar días en vista previa reduce el tiempo respetando el baseline guardado', () {
      final now = DateTime(2026, 7, 1, 9, 0);
      final savedSchedules = [
        buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
        buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '15:00'),
      ];
      final expandedDraftSchedules = [
        buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
        buildSchedule(dayOfWeek: 2, startTime: '11:00', endTime: '15:00'),
        buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '15:00'),
        buildSchedule(dayOfWeek: 4, startTime: '11:00', endTime: '15:00'),
      ];
      final history = [
        buildAttendance(id: '1', checkIn: DateTime(2026, 6, 9, 11, 0), hoursWorked: 4.0),
        buildAttendance(id: '2', checkIn: DateTime(2026, 6, 11, 11, 0), hoursWorked: 4.0),
        buildAttendance(id: '3', checkIn: DateTime(2026, 6, 16, 11, 0), hoursWorked: 4.0),
        buildAttendance(id: '4', checkIn: DateTime(2026, 6, 18, 11, 0), hoursWorked: 4.0),
        buildAttendance(id: '5', checkIn: DateTime(2026, 6, 23, 11, 0), hoursWorked: 4.0),
        buildAttendance(id: '6', checkIn: DateTime(2026, 6, 25, 11, 0), hoursWorked: 4.0),
      ];

      final student = buildStudent(requiredHours: 480.0, accumulatedHours: 280.0);

      final currentEstimate = CompletionEstimateService.calculate(
        student: student,
        schedules: savedSchedules,
        baselineSchedules: savedSchedules,
        attendanceRecords: history,
        now: now,
      );

      final draftEstimate = CompletionEstimateService.calculate(
        student: student,
        schedules: expandedDraftSchedules,
        baselineSchedules: savedSchedules,
        attendanceRecords: history,
        now: now,
      );

      expect(draftEstimate.paceMultiplier, closeTo(currentEstimate.paceMultiplier, 0.001));
      expect(
        draftEstimate.estimatedCompletionDate!.isBefore(
          currentEstimate.estimatedCompletionDate!,
        ),
        isTrue,
      );
      expect(draftEstimate.months, lessThan(currentEstimate.months));
    });

    test('usa respaldo de historial cuando no tiene horario activo configurado', () {
      final now = DateTime(2026, 7, 1, 9, 0);
      final history = [
        buildAttendance(id: '1', checkIn: DateTime(2026, 6, 16, 11, 0), hoursWorked: 4.0),
        buildAttendance(id: '2', checkIn: DateTime(2026, 6, 18, 11, 0), hoursWorked: 4.0),
        buildAttendance(id: '3', checkIn: DateTime(2026, 6, 23, 11, 0), hoursWorked: 4.0),
        buildAttendance(id: '4', checkIn: DateTime(2026, 6, 25, 11, 0), hoursWorked: 4.0),
      ];

      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(requiredHours: 480.0, accumulatedHours: 440.0),
        schedules: const [],
        attendanceRecords: history,
        now: now,
      );

      expect(estimate.source, EstimationSource.historyOnly);
      expect(estimate.hasEstimate, isTrue);
      expect(estimate.effectiveWeeklyHours, greaterThan(0));
      expect(estimate.estimatedCompletionDate, isNotNull);
      expect(estimate.estimatedRemainingSessions, 10);
    });

    test('retorna insufficientData cuando no hay horario ni historial suficiente', () {
      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(requiredHours: 480.0, accumulatedHours: 0.0),
        schedules: const [],
        attendanceRecords: [
          buildAttendance(
            id: 'manual-1',
            checkIn: DateTime(2026, 6, 20, 11, 0),
            hoursWorked: 20.0,
            room: 'Ajuste Manual',
          ),
        ],
        now: DateTime(2026, 7, 1, 9, 0),
      );

      expect(estimate.source, EstimationSource.insufficientData);
      expect(estimate.hasEstimate, isFalse);
      expect(estimate.estimatedCompletionDate, isNull);
    });

    test('calcula correctamente proyección de varios meses (meses, días y horas)', () {
      // 480h requeridas, 0 acumuladas, 16h/semana (Mar-Vie 4h c/u) -> ~30 semanas (~7 meses)
      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(
          studentType: 'servicio_social',
          requiredHours: 480.0,
          accumulatedHours: 0.0,
        ),
        schedules: [
          buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 2, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 4, startTime: '11:00', endTime: '15:00'),
        ],
        attendanceRecords: const [],
        now: DateTime(2026, 1, 6, 9, 0),
      );

      expect(estimate.months, greaterThanOrEqualTo(6));
      expect(estimate.days, inInclusiveRange(0, 30));
      expect(estimate.hours, greaterThan(0));
      expect(estimate.estimatedRemainingSessions, 120);
      expect(estimate.estimatedCompletionDate, isNotNull);
      expect(estimate.paceStatus, PaceHealthStatus.onTrack);
    });

    test('clasifica como needsAdjustment cuando el ritmo semanal o plazo queda apretado', () {
      // Servicio Social (480h), 9h/sem (3 días x 3h) -> ~13 meses (> 12m, <= 16.2m)
      final estimate = CompletionEstimateService.calculate(
        student: buildStudent(
          studentType: 'servicio_social',
          requiredHours: 480.0,
          accumulatedHours: 0.0,
        ),
        schedules: [
          buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '14:00'),
          buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '14:00'),
          buildSchedule(dayOfWeek: 5, startTime: '11:00', endTime: '14:00'),
        ],
        attendanceRecords: const [],
        now: DateTime(2026, 1, 6, 9, 0),
      );

      expect(estimate.paceStatus, PaceHealthStatus.needsAdjustment);
      expect(estimate.paceStatusLabel, 'Necesitas ajustarte más');
    });

    test('clasifica como fallingBehind cuando el horario es muy bajo o el historial va muy mal', () {
      // Caso A: solo 1 día de 3h/sem para 480h -> varios años
      final lowScheduleEstimate = CompletionEstimateService.calculate(
        student: buildStudent(
          studentType: 'servicio_social',
          requiredHours: 480.0,
          accumulatedHours: 20.0,
        ),
        schedules: [
          buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '14:00'),
        ],
        attendanceRecords: const [],
        now: DateTime(2026, 1, 6, 9, 0),
      );

      expect(lowScheduleEstimate.paceStatus, PaceHealthStatus.fallingBehind);
      expect(lowScheduleEstimate.paceStatusLabel, 'Vas mal con tus tiempos');

      // Caso B: horario de 12h/sem pero historial de 6 sesiones con solo 2h cada una y varias faltas
      final poorHistoryEstimate = CompletionEstimateService.calculate(
        student: buildStudent(
          studentType: 'practicas',
          requiredHours: 240.0,
          accumulatedHours: 60.0,
        ),
        schedules: [
          buildSchedule(dayOfWeek: 1, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 3, startTime: '11:00', endTime: '15:00'),
          buildSchedule(dayOfWeek: 5, startTime: '11:00', endTime: '15:00'),
        ],
        attendanceRecords: [
          buildAttendance(id: '1', checkIn: DateTime(2026, 5, 19, 11, 0), hoursWorked: 2.0),
          buildAttendance(id: '2', checkIn: DateTime(2026, 5, 26, 11, 0), hoursWorked: 2.0),
          buildAttendance(id: '3', checkIn: DateTime(2026, 6, 2, 11, 0), hoursWorked: 2.0),
          buildAttendance(id: '4', checkIn: DateTime(2026, 6, 9, 11, 0), hoursWorked: 2.0),
          buildAttendance(id: '5', checkIn: DateTime(2026, 6, 16, 11, 0), hoursWorked: 2.0),
          buildAttendance(id: '6', checkIn: DateTime(2026, 6, 23, 11, 0), hoursWorked: 2.0),
        ],
        now: DateTime(2026, 7, 1, 9, 0),
      );

      expect(poorHistoryEstimate.paceStatus, PaceHealthStatus.fallingBehind);
    });
  });
}
