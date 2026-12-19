import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/date_utils.dart';
import '../models/active_student.dart';
import '../models/attendance_record.dart';
import '../models/blue_lab_log.dart';
import '../models/infraction_models.dart';
import '../models/student.dart';
import '../services/infraction_service.dart';
import '../services/report_notification_service.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

class StudentDashboardState {
  final bool isLoading;
  final bool isRefreshing;
  final Student? student;
  final AttendanceRecord? activeRecord;
  final List<AttendanceRecord> history;
  final List<AttendanceRecord> allRecords;
  final StudentInfractions? infractions;
  final List<HeatmapWeek> heatmapWeeks;
  final List<ActiveStudent> activeStudents;
  final String? errorMessage;
  final String? lastWarningMessage;

  StudentDashboardState({
    this.isLoading = false,
    this.isRefreshing = false,
    this.student,
    this.activeRecord,
    this.history = const [],
    this.allRecords = const [],
    this.infractions,
    this.heatmapWeeks = const [],
    this.activeStudents = const [],
    this.errorMessage,
    this.lastWarningMessage,
  });

  bool get hasActiveSession => activeRecord != null;

  /// Sala sincronizada para mostrar en el perfil del estudiante:
  /// 1. Si hay una sesión activa que no es evento, muestra esa sala.
  /// 2. Si no hay sesión activa, toma la sala del registro de entrada más reciente
  ///    (excluyendo eventos y ajustes manuales).
  /// 3. Si aún no tiene entradas registradas, usa `student.assignedRoom` o 'Por asignar'.
  String get currentDisplayRoom {
    if (activeRecord != null &&
        !activeRecord!.isEvent &&
        activeRecord!.room.trim().isNotEmpty) {
      return activeRecord!.room.trim();
    }

    final records = allRecords.isNotEmpty ? allRecords : history;
    for (final record in records) {
      final room = record.room.trim();
      if (!record.isEvent &&
          room.isNotEmpty &&
          room.toLowerCase() != 'ajuste manual') {
        return room;
      }
    }

    final fallback = student?.assignedRoom.trim();
    if (fallback != null && fallback.isNotEmpty) {
      return fallback;
    }
    return 'Por asignar';
  }

  StudentDashboardState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    Student? student,
    AttendanceRecord? activeRecord,
    bool clearActiveRecord = false,
    List<AttendanceRecord>? history,
    List<AttendanceRecord>? allRecords,
    StudentInfractions? infractions,
    List<HeatmapWeek>? heatmapWeeks,
    List<ActiveStudent>? activeStudents,
    String? errorMessage,
    String? lastWarningMessage,
    bool clearError = false,
    bool clearWarning = false,
  }) {
    return StudentDashboardState(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      student: student ?? this.student,
      activeRecord: clearActiveRecord
          ? null
          : (activeRecord ?? this.activeRecord),
      history: history ?? this.history,
      allRecords: allRecords ?? this.allRecords,
      infractions: infractions ?? this.infractions,
      heatmapWeeks: heatmapWeeks ?? this.heatmapWeeks,
      activeStudents: activeStudents ?? this.activeStudents,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastWarningMessage: clearWarning
          ? null
          : (lastWarningMessage ?? this.lastWarningMessage),
    );
  }
}

final studentProvider =
    NotifierProvider<StudentNotifier, StudentDashboardState>(
      StudentNotifier.new,
    );

class StudentNotifier extends Notifier<StudentDashboardState> {
  String? get _currentUserId => ref.read(authProvider).user?.id;

  @override
  StudentDashboardState build() {
    // Escuchar solo el ID de usuario evita recargar todo Supabase cuando cambia
    // nombre, avatar, isLoading o mensajes de error en authProvider.
    final uid = ref.watch(authProvider.select((a) => a.user?.id));
    if (uid != null) {
      // Diferir llamada asíncrona para no mutar el estado durante el build
      Future.microtask(() => loadData());
      return StudentDashboardState(isLoading: true);
    }
    return StudentDashboardState(isLoading: false);
  }

  Future<void> loadData({bool isRefresh = false}) async {
    final uid = _currentUserId;
    if (uid == null) return;

    if (isRefresh) {
      state = state.copyWith(isRefreshing: true, clearError: true);
    } else {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    try {
      // Solo 2 consultas en paralelo: `allRecords` ya viene ordenado por
      // `check_in DESC`, por lo que `history` (top 15) y `activeRecord`
      // se derivan localmente sin peticiones redundantes.
      final results = await Future.wait([
        SupabaseService.getStudentData(uid),
        SupabaseService.getAllStudentAttendance(uid),
      ]);

      final student = results[0] as Student?;
      final allRecords = results[1] as List<AttendanceRecord>;

      final history = allRecords.length > 15
          ? allRecords.sublist(0, 15)
          : allRecords;

      AttendanceRecord? activeRecord;
      for (final r in allRecords) {
        if (r.isActive) {
          activeRecord = r;
          break;
        }
      }
      // Respaldo de seguridad si el alumno superara el límite por defecto de 1000 filas
      if (activeRecord == null && allRecords.length >= 1000) {
        activeRecord = await SupabaseService.getActiveRecord(uid);
      }

      final infractions = InfractionService.calculateInfractions(
        allRecords,
        null,
        uid,
      );

      final heatmap = InfractionService.generateHeatmapGrid(
        allRecords,
        weeksCount: 16,
      );

      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        student: student,
        activeRecord: activeRecord,
        clearActiveRecord: activeRecord == null,
        history: history,
        allRecords: allRecords,
        infractions: infractions,
        heatmapWeeks: heatmap,
        activeStudents: const [],
      );

      // Si el alumno tiene turno activo hoy o ya registró alguna entrada hoy,
      // cancelar la alerta de tolerancia de hoy sin bloquear el indicador de refresco.
      final todayIso = AppDateUtils.formatIsoDate(DateTime.now());
      final hasCheckedInToday =
          activeRecord != null ||
          allRecords.any(
            (r) => AppDateUtils.formatIsoDate(r.checkIn) == todayIso,
          );
      if (hasCheckedInToday) {
        unawaited(
          ReportNotificationService.cancelTodayEntryReminder().catchError(
            (_) {},
          ),
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: 'Error al cargar información: $e',
      );
    }
  }

  Future<CheckInResult> checkIn({
    required String room,
    required String shift,
    bool isEvent = false,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearWarning: true,
    );

    final result = await SupabaseService.checkIn(
      room: room,
      shift: shift,
      isEvent: isEvent,
    );

    if (result.success) {
      unawaited(
        ReportNotificationService.cancelTodayEntryReminder().catchError((_) {}),
      );
      await loadData();
      if (result.warning != null) {
        state = state.copyWith(lastWarningMessage: result.warning);
      }
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: result.error ?? 'Error desconocido al registrar entrada',
      );
    }

    return result;
  }

  Future<CheckOutResult> checkOut({
    String? earlyDepartureReason,
    BlueLabLogSubmission? blueLabSubmission,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final active = state.activeRecord;
    final authState = ref.read(authProvider);

    final result = await SupabaseService.checkOut(
      earlyDepartureReason: earlyDepartureReason,
    );

    if (result.success) {
      // Si el alumno estuvo en Sala 1 o Todas, guardar la bitácora del Laboratorio Azul
      // en paralelo con la recarga del dashboard para ahorrar un viaje de red.
      if (blueLabSubmission != null && active != null && authState.user != null) {
        final studentName =
            authState.profile?.fullName ??
            authState.user?.email ??
            'Guardián';
        await Future.wait([
          SupabaseService.submitBlueLabLog(
            studentId: authState.user!.id,
            studentName: studentName,
            shift: blueLabSubmission.shift.isNotEmpty
                ? blueLabSubmission.shift
                : 'no_especificado',
            room: active.room,
            submission: blueLabSubmission,
            attendanceId: active.id,
          ),
          loadData(),
        ]);
      } else {
        await loadData();
      }
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: result.error ?? 'Error desconocido al registrar salida',
      );
    }

    return result;
  }

  Future<void> refreshActiveStudents() async {
    try {
      final active = await SupabaseService.getActiveStudents();
      state = state.copyWith(activeStudents: active);
    } catch (_) {}
  }

  void clearWarning() {
    state = state.copyWith(clearWarning: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
