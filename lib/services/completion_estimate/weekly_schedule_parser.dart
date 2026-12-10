import '../../core/constants/app_constants.dart';
import '../../models/student_schedule.dart';

/// Representación normalizada del horario semanal pactado por el estudiante.
class ParsedWeeklySchedule {
  final Map<int, double> hoursByDay;
  final Map<int, int> latestEndMinutesByDay;
  final double weeklyHours;
  final int activeDaysCount;

  const ParsedWeeklySchedule({
    required this.hoursByDay,
    required this.latestEndMinutesByDay,
    required this.weeklyHours,
    required this.activeDaysCount,
  });
}

/// Convierte la lista de `StudentSchedule` en horas válidas por día de la semana
/// (`0=Lun .. 6=Dom`) y último minuto de salida para la simulación.
class WeeklyScheduleParser {
  WeeklyScheduleParser._();

  static ParsedWeeklySchedule parse(List<StudentSchedule> schedules) {
    final hoursByDay = <int, double>{};
    final latestEndMinutesByDay = <int, int>{};

    for (final sch in schedules) {
      if (!sch.isActive) continue;
      final startMins = _parseMinutesOfDay(sch.startTime);
      final endMins = _parseMinutesOfDay(sch.endTime);
      if (startMins == null || endMins == null || endMins <= startMins) {
        continue;
      }

      final durationHours = (endMins - startMins) / 60.0;
      final updatedHours = ((hoursByDay[sch.dayOfWeek] ?? 0.0) + durationHours)
          .clamp(0.0, AppConstants.maxStandardHours);
      hoursByDay[sch.dayOfWeek] = updatedHours;

      final prevEnd = latestEndMinutesByDay[sch.dayOfWeek] ?? 0;
      if (endMins > prevEnd) {
        latestEndMinutesByDay[sch.dayOfWeek] = endMins;
      }
    }

    double weeklyHours = 0.0;
    for (final h in hoursByDay.values) {
      weeklyHours += h;
    }

    return ParsedWeeklySchedule(
      hoursByDay: hoursByDay,
      latestEndMinutesByDay: latestEndMinutesByDay,
      weeklyHours: weeklyHours,
      activeDaysCount: hoursByDay.length,
    );
  }

  static int? _parseMinutesOfDay(String raw) {
    final parts = raw.trim().split(':');
    if (parts.isEmpty) return null;
    final h = int.tryParse(parts[0]);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null || m == null) return null;
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;
    return h * 60 + m;
  }
}
