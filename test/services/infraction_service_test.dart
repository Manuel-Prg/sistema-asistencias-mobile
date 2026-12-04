import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_asistencia_mobile/models/student_schedule.dart';
import 'package:sistema_asistencia_mobile/services/infraction_service.dart';

void main() {
  group('InfractionService.checkIfCheckInIsLate', () {
    final tuesdaySchedule = [
      StudentSchedule(
        id: 'sch-1',
        studentId: 'student-1',
        dayOfWeek: 1, // Martes
        startTime: '11:00:00',
        endTime: '14:00:00',
        isActive: true,
      ),
    ];

    test('marca retardo si entra >15 min tarde sin evento previo hoy', () {
      // Martes 10 de noviembre de 2026 a las 11:30 AM (30 min tarde)
      final checkIn = DateTime(2026, 11, 10, 11, 30);
      final result = InfractionService.checkIfCheckInIsLate(
        checkIn,
        tuesdaySchedule,
      );

      expect(result.isLate, isTrue);
      expect(result.lateMinutes, 30);
    });

    test('NO marca retardo si ya registró un evento hoy (hasEventToday: true)', () {
      // Martes 10 de noviembre de 2026 a las 12:15 PM (75 min después de las 11:00)
      final checkIn = DateTime(2026, 11, 10, 12, 15);
      final result = InfractionService.checkIfCheckInIsLate(
        checkIn,
        tuesdaySchedule,
        hasEventToday: true,
      );

      expect(result.isLate, isFalse);
      expect(result.lateMinutes, 0);
    });

    test('NO marca retardo si entra dentro de los 15 min de tolerancia', () {
      final checkIn = DateTime(2026, 11, 10, 11, 15);
      final result = InfractionService.checkIfCheckInIsLate(
        checkIn,
        tuesdaySchedule,
      );

      expect(result.isLate, isFalse);
      expect(result.lateMinutes, 0);
    });
  });
}
