import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/scheduled_event.dart';
import '../services/report_notification_service.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

class ScheduledEventsState {
  final bool isLoading;
  final List<ScheduledEvent> events;
  final String? errorMessage;

  const ScheduledEventsState({
    this.isLoading = false,
    this.events = const [],
    this.errorMessage,
  });

  /// Eventos desde hoy en adelante.
  List<ScheduledEvent> get upcomingEvents {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return events.where((e) => !e.eventDate.isBefore(today)).toList();
  }

  ScheduledEventsState copyWith({
    bool? isLoading,
    List<ScheduledEvent>? events,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ScheduledEventsState(
      isLoading: isLoading ?? this.isLoading,
      events: events ?? this.events,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final scheduledEventsProvider =
    NotifierProvider<ScheduledEventsNotifier, ScheduledEventsState>(
      ScheduledEventsNotifier.new,
    );

/// Provider con sincronización en tiempo real (`Supabase Realtime`) para el
/// calendario de actividades agendadas por supervisores.
/// También dispara avisos inmediatos cuando se agrega un nuevo evento y programa
/// recordatorios locales (un día antes y el mismo día del evento).
class ScheduledEventsNotifier extends Notifier<ScheduledEventsState> {
  static const String _seenIdsPrefKey = 'known_scheduled_event_ids_v1';

  RealtimeChannel? _channel;

  @override
  ScheduledEventsState build() {
    final userId = ref.watch(authProvider.select((a) => a.user?.id));
    ref.onDispose(() {
      final ch = _channel;
      _channel = null;
      if (ch != null) {
        SupabaseService.unsubscribeChannel(ch);
      }
    });

    if (userId != null) {
      Future.microtask(() {
        loadEvents();
        _startRealtimeSync();
      });
      return const ScheduledEventsState(isLoading: true);
    }

    return const ScheduledEventsState(isLoading: false);
  }

  void _startRealtimeSync() {
    if (_channel != null) return;
    try {
      _channel = SupabaseService.subscribeToScheduledEvents(
        () {
          loadEvents(silent: true);
        },
        onInserted: _handleRealtimeInsertedEvent,
      );
    } catch (e) {
      debugPrint('ScheduledEventsNotifier: Realtime no disponible: $e');
    }
  }

  Future<void> _handleRealtimeInsertedEvent(ScheduledEvent event) async {
    if (!event.isActive || !_isUpcomingOrToday(event)) return;

    final prefs = await SharedPreferences.getInstance();
    final seenList = prefs.getStringList(_seenIdsPrefKey);
    final seenSet = seenList?.toSet() ?? <String>{};

    if (seenSet.add(event.id)) {
      await prefs.setStringList(_seenIdsPrefKey, seenSet.toList());
      await ReportNotificationService.notifyNewScheduledEvent(event);
    }
  }

  Future<void> loadEvents({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    try {
      final list = await SupabaseService.getScheduledEvents();
      state = state.copyWith(
        isLoading: false,
        events: list,
        clearError: true,
      );

      await _detectAndNotifyNewEvents(list);
      await ReportNotificationService.scheduleEventReminders(list);
    } catch (e) {
      debugPrint('ScheduledEventsNotifier: Error cargando eventos: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No se pudieron sincronizar las actividades programadas.',
      );
    }
  }

  /// Re-sincroniza los recordatorios locales de eventos (p. ej. al activar
  /// las notificaciones en Configuración o el Onboarding).
  Future<void> syncEventReminders() async {
    await ReportNotificationService.scheduleEventReminders(state.events);
  }

  Future<void> _detectAndNotifyNewEvents(List<ScheduledEvent> list) async {
    final prefs = await SharedPreferences.getInstance();
    final savedIds = prefs.getStringList(_seenIdsPrefKey);

    final currentIds = list.map((e) => e.id).toSet();

    // Primera sincronización tras instalar/actualizar: registrar IDs existentes
    // sin spamear notificaciones de eventos que ya estaban en el calendario.
    if (savedIds == null) {
      await prefs.setStringList(_seenIdsPrefKey, currentIds.toList());
      return;
    }

    final seenSet = savedIds.toSet();
    final newlyAdded = list
        .where(
          (e) => e.isActive && _isUpcomingOrToday(e) && !seenSet.contains(e.id),
        )
        .toList();

    if (newlyAdded.isNotEmpty) {
      // Limitar a 3 alertas simultáneas para no saturar si se cargaron muchos de golpe
      for (final event in newlyAdded.take(3)) {
        await ReportNotificationService.notifyNewScheduledEvent(event);
      }
    }

    // Conservar IDs conocidos vigentes para evitar crecimiento indefinido
    final updatedSeen = {...seenSet.intersection(currentIds), ...currentIds};
    await prefs.setStringList(_seenIdsPrefKey, updatedSeen.toList());
  }

  bool _isUpcomingOrToday(ScheduledEvent event) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDay = DateTime(
      event.eventDate.year,
      event.eventDate.month,
      event.eventDate.day,
    );
    return !eventDay.isBefore(today);
  }
}
