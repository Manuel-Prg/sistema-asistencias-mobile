import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/scheduled_event.dart';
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
class ScheduledEventsNotifier extends Notifier<ScheduledEventsState> {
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
      _channel = SupabaseService.subscribeToScheduledEvents(() {
        loadEvents(silent: true);
      });
    } catch (e) {
      debugPrint('ScheduledEventsNotifier: Realtime no disponible: $e');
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
    } catch (e) {
      debugPrint('ScheduledEventsNotifier: Error cargando eventos: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No se pudieron sincronizar las actividades programadas.',
      );
    }
  }
}
