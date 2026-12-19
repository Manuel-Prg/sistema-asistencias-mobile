import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/date_utils.dart';
import '../models/student_schedule.dart';
import '../services/report_notification_service.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';
import 'student_provider.dart';

class ScheduleState {
  final bool isLoading;
  final bool isSaving;
  final List<StudentSchedule> schedules;
  final String? errorMessage;
  final String? successMessage;

  ScheduleState({
    this.isLoading = false,
    this.isSaving = false,
    this.schedules = const [],
    this.errorMessage,
    this.successMessage,
  });

  ScheduleState copyWith({
    bool? isLoading,
    bool? isSaving,
    List<StudentSchedule>? schedules,
    String? errorMessage,
    String? successMessage,
    bool clearMessages = false,
  }) {
    return ScheduleState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      schedules: schedules ?? this.schedules,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearMessages
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}

final scheduleProvider = NotifierProvider<ScheduleNotifier, ScheduleState>(
  ScheduleNotifier.new,
);

class ScheduleNotifier extends Notifier<ScheduleState> {
  String? get _currentUserId => ref.read(authProvider).user?.id;

  @override
  ScheduleState build() {
    // Escuchar solo el ID de usuario evita recargar horarios y reprogramar
    // notificaciones cuando cambian otros campos de authProvider.
    final uid = ref.watch(authProvider.select((a) => a.user?.id));
    if (uid != null) {
      Future.microtask(() => loadSchedules());
      return ScheduleState(isLoading: true);
    }
    return ScheduleState(isLoading: false);
  }

  Future<void> loadSchedules() async {
    final uid = _currentUserId;
    if (uid == null) return;
    state = state.copyWith(isLoading: true, clearMessages: true);

    try {
      final list = await SupabaseService.getStudentSchedules(uid);
      state = state.copyWith(isLoading: false, schedules: list);
      // Sincronizar alertas locales en segundo plano sin bloquear el refresco de UI
      unawaited(syncToleranceReminders(list).catchError((_) {}));
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al cargar horarios: $e',
      );
    }
  }

  /// Sincroniza las alertas de tolerancia de entrada con el horario actual,
  /// omitiendo el día de hoy si el alumno ya registró asistencia hoy.
  Future<void> syncToleranceReminders([List<StudentSchedule>? overrideList]) async {
    final schedules = overrideList ?? state.schedules;
    final studentState = ref.read(studentProvider);
    final todayIso = AppDateUtils.formatIsoDate(DateTime.now());
    final hasCheckedInToday =
        studentState.activeRecord != null ||
        studentState.allRecords.any(
          (r) => AppDateUtils.formatIsoDate(r.checkIn) == todayIso,
        );

    await ReportNotificationService.scheduleEntryToleranceReminders(
      schedules,
      skipToday: hasCheckedInToday,
    );
  }

  Future<bool> saveAllSchedules(List<dynamic> dayForms) async {
    final uid = _currentUserId;
    if (uid == null) {
      state = state.copyWith(errorMessage: 'No se encontró la sesión del usuario.');
      return false;
    }
    state = state.copyWith(isSaving: true, clearMessages: true);

    try {
      final existingMap = {for (var s in state.schedules) s.dayOfWeek: s.id};

      final payload = dayForms.map((f) {
        final start = f.startTime as String;
        final end = f.endTime as String;
        final data = <String, dynamic>{
          'student_id': uid,
          'day_of_week': f.dayOfWeek as int,
          'start_time': start.length == 5 ? '$start:00' : start,
          'end_time': end.length == 5 ? '$end:00' : end,
          'is_active': f.isActive as bool,
        };
        if (existingMap.containsKey(f.dayOfWeek) && existingMap[f.dayOfWeek] != null) {
          data['id'] = existingMap[f.dayOfWeek];
        } else {
          data['id'] = SupabaseService.generateUuid();
        }
        return data;
      }).toList();

      await SupabaseService.saveAllSchedules(
        userId: uid,
        schedules: payload,
      );

      await loadSchedules();
      state = state.copyWith(
        isSaving: false,
        successMessage: '¡Horario semanal guardado correctamente!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Error al guardar horario: $e',
      );
      return false;
    }
  }

  Future<bool> saveSchedule({
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    required bool isActive,
  }) async {
    final uid = _currentUserId;
    if (uid == null) return false;
    state = state.copyWith(isSaving: true, clearMessages: true);

    try {
      final existingId = state.schedules.where((s) => s.dayOfWeek == dayOfWeek).firstOrNull?.id;
      await SupabaseService.saveSchedule(
        userId: uid,
        dayOfWeek: dayOfWeek,
        startTime: startTime,
        endTime: endTime,
        isActive: isActive,
        id: existingId,
      );

      await loadSchedules();
      state = state.copyWith(
        isSaving: false,
        successMessage: 'Horario actualizado correctamente',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Error al guardar horario: $e',
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(clearMessages: true);
  }
}
