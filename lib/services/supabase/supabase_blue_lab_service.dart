import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/date_utils.dart';
import '../../models/blue_lab_log.dart';

/// Servicio de Supabase para guardar la bitácora del Laboratorio Azul (`blue_lab_logs`).
class SupabaseBlueLabService {
  SupabaseBlueLabService._();

  static SupabaseClient get _client => Supabase.instance.client;

  /// Registra la bitácora de entrega del Laboratorio Azul en Supabase.
  /// Retorna `true` si se guardó correctamente; en caso de error (ej. tabla aún
  /// no creada en BD) lo registra sin bloquear el check-out del estudiante.
  static Future<bool> submitLog({
    required String studentId,
    required String studentName,
    required String shift,
    required String room,
    required BlueLabLogSubmission submission,
    String? attendanceId,
  }) async {
    try {
      final now = DateTime.now();
      final payload = <String, dynamic>{
        'student_id': studentId,
        'student_name': studentName,
        'log_date': AppDateUtils.formatIsoDate(now),
        'shift': shift,
        'room': room,
        'checklist': submission.checklistJson,
        'observations': submission.observations.trim().isEmpty
            ? null
            : submission.observations.trim(),
        'overall_status': submission.overallStatus.dbValue,
      };
      if (attendanceId != null && attendanceId.isNotEmpty) {
        payload['attendance_id'] = attendanceId;
      }

      await _client.from('blue_lab_logs').insert(payload);
      return true;
    } catch (e) {
      debugPrint('SupabaseBlueLabService: Error guardando bitácora: $e');
      return false;
    }
  }
}
