import '../../core/constants/app_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/mexican_business_days.dart';
import '../../models/attendance_record.dart';
import '../../models/infraction_models.dart';
import '../infraction_service.dart';
import 'weekly_schedule_parser.dart';

/// Métricas históricas agregadas a partir de los registros de asistencia.
class AttendanceHistoryStats {
  final int validAttendedDaysCount;
  final double? averageRegularDayHours;
  final double? averageAnyDayHours;
  final double historicalWeeklyHours;
  final double? attendanceRate;
  final double reliability;
  final bool hasWindowBaselineRate;

  const AttendanceHistoryStats({
    required this.validAttendedDaysCount,
    required this.averageRegularDayHours,
    required this.averageAnyDayHours,
    required this.historicalWeeklyHours,
    required this.attendanceRate,
    required this.reliability,
    required this.hasWindowBaselineRate,
  });
}

/// Analiza el historial de asistencias para obtener promedio diario, constancia
/// y el multiplicador de ritmo real frente al horario pactado.
class AttendanceHistoryAnalyzer {
  AttendanceHistoryAnalyzer._();

  static const int minSessionsForAdjustment = 3;
  static const int minSessionsForFallback = 2;
  static const int _historyLookbackDays = 56; // 8 semanas recientes

  /// Analiza [records] separando días regulares, eventos y faltas injustificadas.
  static AttendanceHistoryStats analyze({
    required List<AttendanceRecord> records,
    required DateTime today,
    required ParsedWeeklySchedule baselineSchedule,
    required bool excludeMexicanHolidays,
  }) {
    final regularHoursByDate = <String, double>{};
    final allHoursByDate = <String, double>{};
    final attendedDateMap = <String, DateTime>{};
    final faltaDates = <String, DateTime>{};

    for (final rec in records) {
      final roomLower = rec.room.trim().toLowerCase();
      if (roomLower == 'ajuste manual') continue;

      final localCheckIn = rec.checkIn.toLocal();
      final dayDate = DateTime(
        localCheckIn.year,
        localCheckIn.month,
        localCheckIn.day,
      );
      if (dayDate.isAfter(today)) continue;

      final key = AppDateUtils.formatIsoDate(dayDate);
      final status = InfractionService.classifyRecord(rec);

      if (status == RecordStatus.falta) {
        faltaDates[key] = dayDate;
        continue;
      }

      if (rec.checkOut == null) continue;

      final worked = _extractRecordHours(rec);
      if (worked <= 0.01) continue;

      attendedDateMap[key] = dayDate;
      allHoursByDate[key] = (allHoursByDate[key] ?? 0.0) + worked;

      if (!rec.isEvent) {
        regularHoursByDate[key] = (regularHoursByDate[key] ?? 0.0) + worked;
      }
    }

    if (attendedDateMap.isEmpty) {
      return const AttendanceHistoryStats(
        validAttendedDaysCount: 0,
        averageRegularDayHours: null,
        averageAnyDayHours: null,
        historicalWeeklyHours: 0.0,
        attendanceRate: null,
        reliability: 1.0,
        hasWindowBaselineRate: false,
      );
    }

    final windowCutoff = today.subtract(
      const Duration(days: _historyLookbackDays),
    );

    final recentRegularEntries = regularHoursByDate.entries.where((e) {
      final dt = attendedDateMap[e.key]!;
      return !dt.isBefore(windowCutoff);
    }).toList();

    final usedRegularEntries =
        recentRegularEntries.length >= minSessionsForAdjustment
        ? recentRegularEntries
        : regularHoursByDate.entries.toList();

    double? avgRegularDayHours;
    if (usedRegularEntries.isNotEmpty) {
      final sum = usedRegularEntries.fold<double>(
        0.0,
        (acc, e) => acc + e.value.clamp(0.0, AppConstants.maxStandardHours),
      );
      avgRegularDayHours = sum / usedRegularEntries.length;
    }

    final avgAnyDayHours =
        allHoursByDate.values.fold<double>(0.0, (a, b) => a + b) /
        allHoursByDate.length;

    final allDates = attendedDateMap.values.toList()..sort();
    final earliestDate = allDates.first;
    final windowStart = earliestDate.isAfter(windowCutoff)
        ? earliestDate
        : windowCutoff;
    final yesterday = today.subtract(const Duration(days: 1));
    final spanDays = today.difference(windowStart).inDays;

    double totalWindowHours = 0.0;
    int attendedInWindow = 0;
    for (final entry in attendedDateMap.entries) {
      final dt = entry.value;
      if (!dt.isBefore(windowStart) && !dt.isAfter(today)) {
        totalWindowHours += allHoursByDate[entry.key] ?? 0.0;
      }
      if (!dt.isBefore(windowStart) && !dt.isAfter(yesterday)) {
        attendedInWindow++;
      }
    }

    int faltasInWindow = 0;
    for (final dt in faltaDates.values) {
      if (!dt.isBefore(windowStart) && !dt.isAfter(yesterday)) {
        faltasInWindow++;
      }
    }

    final effectiveWeeks = (spanDays / 7.0).clamp(1.0, 8.0);
    final historicalWeeklyHours = totalWindowHours / effectiveWeeks;

    final reliability = (attendedInWindow + faltasInWindow) > 0
        ? (attendedInWindow / (attendedInWindow + faltasInWindow)).clamp(
            0.50,
            1.0,
          )
        : 1.0;

    final attendanceRate = _computeBaselineAttendanceRate(
      baselineSchedule: baselineSchedule,
      windowStart: windowStart,
      yesterday: yesterday,
      spanDays: spanDays,
      attendedInWindow: attendedInWindow,
      excludeMexicanHolidays: excludeMexicanHolidays,
    );

    return AttendanceHistoryStats(
      validAttendedDaysCount: attendedDateMap.length,
      averageRegularDayHours: avgRegularDayHours,
      averageAnyDayHours: avgAnyDayHours,
      historicalWeeklyHours: historicalWeeklyHours,
      attendanceRate: attendanceRate,
      reliability: reliability,
      hasWindowBaselineRate: attendanceRate != null,
    );
  }

  /// Calcula el multiplicador de ritmo aplicando suavizado de confianza
  /// según el número de asistencias históricas registradas.
  static double computePaceMultiplier({
    required AttendanceHistoryStats historyStats,
    required ParsedWeeklySchedule targetSchedule,
    required ParsedWeeklySchedule baselineSchedule,
  }) {
    final referenceSchedule = baselineSchedule.activeDaysCount > 0
        ? baselineSchedule
        : targetSchedule;
    final avgScheduledDayHours =
        referenceSchedule.weeklyHours / referenceSchedule.activeDaysCount;

    final double hoursFulfillment;
    if (historyStats.averageRegularDayHours != null &&
        avgScheduledDayHours > 0) {
      hoursFulfillment =
          (historyStats.averageRegularDayHours! / avgScheduledDayHours).clamp(
            0.55,
            1.35,
          );
    } else {
      hoursFulfillment = 1.0;
    }

    final double attendanceFactor = historyStats.hasWindowBaselineRate
        ? historyStats.attendanceRate!
        : historyStats.reliability;

    final rawFactor = (attendanceFactor * hoursFulfillment).clamp(0.45, 1.40);

    // Con 3 sesiones pesa 50%, llegando a 100% a partir de 6 sesiones
    final confidence = (historyStats.validAttendedDaysCount / 6.0).clamp(
      0.5,
      1.0,
    );
    return 1.0 + (rawFactor - 1.0) * confidence;
  }

  static double? _computeBaselineAttendanceRate({
    required ParsedWeeklySchedule baselineSchedule,
    required DateTime windowStart,
    required DateTime yesterday,
    required int spanDays,
    required int attendedInWindow,
    required bool excludeMexicanHolidays,
  }) {
    if (baselineSchedule.activeDaysCount <= 0 ||
        spanDays < 14 ||
        yesterday.isBefore(windowStart)) {
      return null;
    }

    int expectedDays = 0;
    DateTime cursor = windowStart;
    while (!cursor.isAfter(yesterday)) {
      final schDay = AppDateUtils.dartWeekdayToScheduleDay(cursor.weekday);
      final isScheduled = baselineSchedule.hoursByDay.containsKey(schDay);
      final isHoliday =
          excludeMexicanHolidays &&
          MexicanBusinessDays.isMexicanHoliday(cursor);
      if (isScheduled && !isHoliday) {
        expectedDays++;
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    if (expectedDays < 4) return null;
    return (attendedInWindow / expectedDays).clamp(0.45, 1.15);
  }

  static double _extractRecordHours(AttendanceRecord record) {
    if (record.hoursWorked != null && record.hoursWorked! > 0) {
      return record.hoursWorked!;
    }
    if (record.checkOut == null) return 0.0;
    final diffMins = record.checkOut!.difference(record.checkIn).inMinutes;
    if (diffMins <= 0) return 0.0;
    var hours = diffMins / 60.0;
    if (record.isEvent) hours *= 2.0;
    final limit = record.isEvent
        ? AppConstants.maxEventHours
        : AppConstants.maxStandardHours;
    return hours > limit ? limit : hours;
  }
}
