import '../../core/constants/app_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/mexican_business_days.dart';
import '../../models/attendance_record.dart';
import 'weekly_schedule_parser.dart';

/// Resultado de la simulación día a día sobre el calendario real.
class CalendarSimulationResult {
  final DateTime completionDate;
  final int sessions;
  final double finalDayHours;
  final int holidaysSkipped;

  const CalendarSimulationResult({
    required this.completionDate,
    required this.sessions,
    required this.finalDayHours,
    required this.holidaysSkipped,
  });
}

/// Simula el avance diario sobre el calendario real (descontando feriados)
/// y convierte rangos de fechas en meses calendario y días exactos.
class CompletionCalendarSimulator {
  CompletionCalendarSimulator._();

  static const int maxSimulationDays = 1825; // Tope de seguridad: 5 años

  /// Determina si la simulación inicia hoy o mañana (si ya asistió hoy o ya pasó su turno).
  static DateTime resolveStartDate({
    required DateTime referenceNow,
    required DateTime today,
    required ParsedWeeklySchedule parsedSchedule,
    required List<AttendanceRecord> attendanceRecords,
  }) {
    final todayIso = AppDateUtils.formatIsoDate(today);
    final hasCompletedToday = attendanceRecords.any((r) {
      if (r.room.trim().toLowerCase() == 'ajuste manual') return false;
      return r.checkOut != null &&
          AppDateUtils.formatIsoDate(r.checkIn) == todayIso;
    });

    if (hasCompletedToday) {
      return today.add(const Duration(days: 1));
    }

    final todayScheduleDay = AppDateUtils.dartWeekdayToScheduleDay(
      today.weekday,
    );
    final latestEndMins = parsedSchedule.latestEndMinutesByDay[todayScheduleDay];
    if (latestEndMins != null) {
      final nowMins = referenceNow.hour * 60 + referenceNow.minute;
      if (nowMins >= latestEndMins) {
        return today.add(const Duration(days: 1));
      }
    }

    return today;
  }

  /// Simula día por día en el calendario real hasta completar [remainingHours].
  static CalendarSimulationResult simulate({
    required DateTime startDate,
    required double remainingHours,
    required Map<int, double> hoursByDay,
    required double paceMultiplier,
    required bool excludeMexicanHolidays,
  }) {
    var cursor = startDate;
    var hoursLeft = remainingHours;
    var sessions = 0;
    var holidaysSkipped = 0;

    for (int step = 0; step < maxSimulationDays; step++) {
      final scheduleDay = AppDateUtils.dartWeekdayToScheduleDay(cursor.weekday);
      final scheduledHours = hoursByDay[scheduleDay];

      if (scheduledHours != null && scheduledHours > 0) {
        final isHoliday =
            excludeMexicanHolidays &&
            MexicanBusinessDays.isMexicanHoliday(cursor);
        if (isHoliday) {
          holidaysSkipped++;
        } else {
          final dailyEffective = scheduledHours * paceMultiplier;
          sessions++;
          if (hoursLeft <= dailyEffective + 1e-6) {
            return CalendarSimulationResult(
              completionDate: cursor,
              sessions: sessions,
              finalDayHours: hoursLeft.clamp(0.1, dailyEffective),
              holidaysSkipped: holidaysSkipped,
            );
          }
          hoursLeft -= dailyEffective;
        }
      }

      cursor = cursor.add(const Duration(days: 1));
    }

    return CalendarSimulationResult(
      completionDate: cursor,
      sessions: sessions,
      finalDayHours: hoursLeft.clamp(0.1, AppConstants.maxStandardHours),
      holidaysSkipped: holidaysSkipped,
    );
  }

  /// Calcula la diferencia exacta en meses calendario y días restantes entre dos fechas.
  static ({int months, int days}) calendarBreakdown(
    DateTime start,
    DateTime end,
  ) {
    if (!end.isAfter(start)) {
      return (months: 0, days: 0);
    }

    var months = 0;
    while (true) {
      final next = addMonthsClamped(start, months + 1);
      if (next.isAfter(end)) break;
      months++;
    }

    final afterMonths = addMonthsClamped(start, months);
    final days = end.difference(afterMonths).inDays;
    return (months: months, days: days);
  }

  /// Suma [monthsToAdd] meses respetando el último día del mes destino
  /// (p. ej. 31 ene + 1 mes = 28/29 feb).
  static DateTime addMonthsClamped(DateTime base, int monthsToAdd) {
    final totalMonths = (base.year * 12 + (base.month - 1)) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final maxDayInTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay = base.day > maxDayInTargetMonth
        ? maxDayInTargetMonth
        : base.day;
    return DateTime(targetYear, targetMonth, clampedDay);
  }

  static double roundOneDecimal(double value) {
    final rounded = (value * 10).round() / 10.0;
    return rounded < 0 ? 0.0 : rounded;
  }
}
