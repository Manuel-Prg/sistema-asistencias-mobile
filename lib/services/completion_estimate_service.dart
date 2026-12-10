import '../models/attendance_record.dart';
import '../models/completion_estimate.dart';
import '../models/student.dart';
import '../models/student_schedule.dart';
import 'completion_estimate/attendance_history_analyzer.dart';
import 'completion_estimate/completion_calendar_simulator.dart';
import 'completion_estimate/pace_health_evaluator.dart';
import 'completion_estimate/weekly_schedule_parser.dart';

/// Servicio orquestador para calcular el tiempo estimado (meses, días y horas)
/// que le falta a un estudiante para completar su programa
/// (`servicio_social`, `practicas`, `convenio_dual`) combinando:
/// 1. Horas requeridas y acumuladas de su programa.
/// 2. Días y horas configurados en su calendario/horario semanal.
/// 3. Ritmo real estimado a partir de su historial de asistencias.
class CompletionEstimateService {
  CompletionEstimateService._();

  /// Calcula la estimación de término para [student] con su horario [schedules]
  /// y su historial completo [attendanceRecords].
  ///
  /// [baselineSchedules] es opcional y representa el horario previamente guardado
  /// en base de datos; se usa cuando [schedules] corresponde a una vista previa
  /// en edición para que el cumplimiento histórico se mida contra el horario
  /// previo y luego se proyecte sobre el nuevo horario propuesto.
  static CompletionEstimate calculate({
    required Student student,
    required List<StudentSchedule> schedules,
    required List<AttendanceRecord> attendanceRecords,
    List<StudentSchedule>? baselineSchedules,
    bool excludeMexicanHolidays = true,
    DateTime? now,
  }) {
    final referenceNow = (now ?? DateTime.now()).toLocal();
    final today = DateTime(
      referenceNow.year,
      referenceNow.month,
      referenceNow.day,
    );

    final requirement = ProgramRequirement.fromStudentType(student.studentType);
    final requiredHours = student.requiredHours > 0
        ? student.requiredHours
        : requirement.defaultRequiredHours;
    final accumulated = student.accumulatedHours.clamp(0.0, double.infinity);
    final remaining = (requiredHours - accumulated).clamp(0.0, double.infinity);

    final parsedSchedule = WeeklyScheduleParser.parse(schedules);
    final parsedBaseline = baselineSchedules != null
        ? WeeklyScheduleParser.parse(baselineSchedules)
        : parsedSchedule;

    final historyStats = AttendanceHistoryAnalyzer.analyze(
      records: attendanceRecords,
      today: today,
      baselineSchedule: parsedBaseline,
      excludeMexicanHolidays: excludeMexicanHolidays,
    );

    // 1. Caso: ya completó la meta de horas
    final isExplicitlyCompleted =
        student.status?.trim().toLowerCase() == 'completed';
    if (isExplicitlyCompleted || remaining <= 0.01) {
      return _buildCompleted(
        student: student,
        requirement: requirement,
        requiredHours: requiredHours,
        accumulated: accumulated,
        today: today,
        parsedSchedule: parsedSchedule,
        historyStats: historyStats,
      );
    }

    // 2. Caso principal: el alumno tiene días activos en su horario semanal
    if (parsedSchedule.weeklyHours > 0 && parsedSchedule.activeDaysCount > 0) {
      return _buildFromSchedule(
        student: student,
        requirement: requirement,
        requiredHours: requiredHours,
        accumulated: accumulated,
        remaining: remaining,
        referenceNow: referenceNow,
        today: today,
        parsedSchedule: parsedSchedule,
        parsedBaseline: parsedBaseline,
        historyStats: historyStats,
        attendanceRecords: attendanceRecords,
        excludeMexicanHolidays: excludeMexicanHolidays,
      );
    }

    // 3. Respaldo: sin horario configurado, pero con historial suficiente
    if (historyStats.validAttendedDaysCount >=
            AttendanceHistoryAnalyzer.minSessionsForFallback &&
        historyStats.historicalWeeklyHours > 0.25) {
      return _buildFromHistoryFallback(
        student: student,
        requirement: requirement,
        requiredHours: requiredHours,
        accumulated: accumulated,
        remaining: remaining,
        today: today,
        historyStats: historyStats,
      );
    }

    // 4. Sin horario y sin historial suficiente
    return CompletionEstimate(
      studentId: student.id,
      studentType: student.studentType,
      programLabel: requirement.label,
      requiredHours: requiredHours,
      accumulatedHours: accumulated,
      remainingHours: remaining,
      months: 0,
      days: 0,
      hours: CompletionCalendarSimulator.roundOneDecimal(remaining),
      estimatedCompletionDate: null,
      estimatedRemainingSessions: 0,
      scheduledWeeklyHours: 0.0,
      scheduledDaysPerWeek: 0,
      effectiveWeeklyHours: 0.0,
      historicalAverageSessionHours: historyStats.averageRegularDayHours,
      attendanceConsistency: null,
      paceMultiplier: 1.0,
      validHistorySessions: historyStats.validAttendedDaysCount,
      holidaysSkipped: 0,
      source: EstimationSource.insufficientData,
      paceStatus: PaceHealthStatus.insufficientData,
    );
  }

  static CompletionEstimate _buildCompleted({
    required Student student,
    required ProgramRequirement requirement,
    required double requiredHours,
    required double accumulated,
    required DateTime today,
    required ParsedWeeklySchedule parsedSchedule,
    required AttendanceHistoryStats historyStats,
  }) {
    return CompletionEstimate(
      studentId: student.id,
      studentType: student.studentType,
      programLabel: requirement.label,
      requiredHours: requiredHours,
      accumulatedHours: accumulated,
      remainingHours: 0.0,
      months: 0,
      days: 0,
      hours: 0.0,
      estimatedCompletionDate: student.completedAt?.toLocal() ?? today,
      estimatedRemainingSessions: 0,
      scheduledWeeklyHours: parsedSchedule.weeklyHours,
      scheduledDaysPerWeek: parsedSchedule.activeDaysCount,
      effectiveWeeklyHours: parsedSchedule.weeklyHours,
      historicalAverageSessionHours: historyStats.averageRegularDayHours,
      attendanceConsistency: historyStats.attendanceRate,
      paceMultiplier: 1.0,
      validHistorySessions: historyStats.validAttendedDaysCount,
      holidaysSkipped: 0,
      source: EstimationSource.completed,
      paceStatus: PaceHealthStatus.completed,
    );
  }

  static CompletionEstimate _buildFromSchedule({
    required Student student,
    required ProgramRequirement requirement,
    required double requiredHours,
    required double accumulated,
    required double remaining,
    required DateTime referenceNow,
    required DateTime today,
    required ParsedWeeklySchedule parsedSchedule,
    required ParsedWeeklySchedule parsedBaseline,
    required AttendanceHistoryStats historyStats,
    required List<AttendanceRecord> attendanceRecords,
    required bool excludeMexicanHolidays,
  }) {
    final hasEnoughHistory =
        historyStats.validAttendedDaysCount >=
        AttendanceHistoryAnalyzer.minSessionsForAdjustment;

    final double paceMultiplier;
    final EstimationSource source;

    if (hasEnoughHistory) {
      paceMultiplier = AttendanceHistoryAnalyzer.computePaceMultiplier(
        historyStats: historyStats,
        targetSchedule: parsedSchedule,
        baselineSchedule: parsedBaseline,
      );
      source = EstimationSource.scheduleAndHistory;
    } else {
      paceMultiplier = 1.0;
      source = EstimationSource.scheduleOnly;
    }

    final startDate = CompletionCalendarSimulator.resolveStartDate(
      referenceNow: referenceNow,
      today: today,
      parsedSchedule: parsedSchedule,
      attendanceRecords: attendanceRecords,
    );

    final sim = CompletionCalendarSimulator.simulate(
      startDate: startDate,
      remainingHours: remaining,
      hoursByDay: parsedSchedule.hoursByDay,
      paceMultiplier: paceMultiplier,
      excludeMexicanHolidays: excludeMexicanHolidays,
    );

    final breakdown = CompletionCalendarSimulator.calendarBreakdown(
      today,
      sim.completionDate,
    );
    final effectiveWeekly = parsedSchedule.weeklyHours * paceMultiplier;
    final paceStatus = PaceHealthEvaluator.evaluate(
      requiredHours: requiredHours,
      remainingHours: remaining,
      months: breakdown.months,
      days: breakdown.days,
      effectiveWeeklyHours: effectiveWeekly,
      paceMultiplier: paceMultiplier,
      source: source,
      requirement: requirement,
    );

    return CompletionEstimate(
      studentId: student.id,
      studentType: student.studentType,
      programLabel: requirement.label,
      requiredHours: requiredHours,
      accumulatedHours: accumulated,
      remainingHours: remaining,
      months: breakdown.months,
      days: breakdown.days,
      hours: CompletionCalendarSimulator.roundOneDecimal(sim.finalDayHours),
      estimatedCompletionDate: sim.completionDate,
      estimatedRemainingSessions: sim.sessions,
      scheduledWeeklyHours: parsedSchedule.weeklyHours,
      scheduledDaysPerWeek: parsedSchedule.activeDaysCount,
      effectiveWeeklyHours: effectiveWeekly,
      historicalAverageSessionHours: historyStats.averageRegularDayHours,
      attendanceConsistency: historyStats.attendanceRate,
      paceMultiplier: paceMultiplier,
      validHistorySessions: historyStats.validAttendedDaysCount,
      holidaysSkipped: sim.holidaysSkipped,
      source: source,
      paceStatus: paceStatus,
    );
  }

  static CompletionEstimate _buildFromHistoryFallback({
    required Student student,
    required ProgramRequirement requirement,
    required double requiredHours,
    required double accumulated,
    required double remaining,
    required DateTime today,
    required AttendanceHistoryStats historyStats,
  }) {
    final weeklyPace = historyStats.historicalWeeklyHours;
    final avgSession =
        historyStats.averageRegularDayHours ??
        historyStats.averageAnyDayHours ??
        3.0;
    final sessions = (remaining / avgSession).ceil().clamp(1, 9999);
    final totalCalendarDays = (remaining / weeklyPace) * 7.0;
    final wholeDays = totalCalendarDays.floor().clamp(
      0,
      CompletionCalendarSimulator.maxSimulationDays,
    );
    final completionDate = today.add(Duration(days: wholeDays));
    final breakdown = CompletionCalendarSimulator.calendarBreakdown(
      today,
      completionDate,
    );

    final priorSessionsHours = (sessions - 1) * avgSession;
    final finalSessionHours = (remaining - priorSessionsHours).clamp(
      0.1,
      avgSession,
    );
    final paceStatus = PaceHealthEvaluator.evaluate(
      requiredHours: requiredHours,
      remainingHours: remaining,
      months: breakdown.months,
      days: breakdown.days,
      effectiveWeeklyHours: weeklyPace,
      paceMultiplier: 1.0,
      source: EstimationSource.historyOnly,
      requirement: requirement,
    );

    return CompletionEstimate(
      studentId: student.id,
      studentType: student.studentType,
      programLabel: requirement.label,
      requiredHours: requiredHours,
      accumulatedHours: accumulated,
      remainingHours: remaining,
      months: breakdown.months,
      days: breakdown.days,
      hours: CompletionCalendarSimulator.roundOneDecimal(finalSessionHours),
      estimatedCompletionDate: completionDate,
      estimatedRemainingSessions: sessions,
      scheduledWeeklyHours: 0.0,
      scheduledDaysPerWeek: 0,
      effectiveWeeklyHours: weeklyPace,
      historicalAverageSessionHours: historyStats.averageRegularDayHours,
      attendanceConsistency: historyStats.attendanceRate,
      paceMultiplier: 1.0,
      validHistorySessions: historyStats.validAttendedDaysCount,
      holidaysSkipped: 0,
      source: EstimationSource.historyOnly,
      paceStatus: paceStatus,
    );
  }
}
