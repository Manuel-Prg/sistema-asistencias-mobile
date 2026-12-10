import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/completion_estimate.dart';
import '../services/completion_estimate_service.dart';
import 'schedule_provider.dart';
import 'student_provider.dart';

/// Provee la estimación reactiva de tiempo restante (meses, días y horas)
/// combinando los datos del alumno, su horario semanal guardado y su historial
/// completo de asistencias.
final completionEstimateProvider = Provider<CompletionEstimate?>((ref) {
  final student = ref.watch(studentProvider.select((s) => s.student));
  if (student == null) return null;

  final allRecords = ref.watch(studentProvider.select((s) => s.allRecords));
  final schedules = ref.watch(scheduleProvider.select((s) => s.schedules));

  return CompletionEstimateService.calculate(
    student: student,
    schedules: schedules,
    attendanceRecords: allRecords,
  );
});
