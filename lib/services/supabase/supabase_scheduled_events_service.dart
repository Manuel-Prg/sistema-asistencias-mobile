import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/date_utils.dart';
import '../../models/scheduled_event.dart';

/// Servicio de sincronización y lectura del calendario de actividades (`scheduled_events`).
/// Solo los supervisores pueden escribir desde la plataforma web; la app móvil
/// consulta y sincroniza en tiempo real.
class SupabaseScheduledEventsService {
  SupabaseScheduledEventsService._();

  static SupabaseClient get _client => Supabase.instance.client;

  /// Obtiene los eventos activos desde el inicio del mes actual en adelante.
  static Future<List<ScheduledEvent>> getScheduledEvents() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);

    final response = await _client
        .from('scheduled_events')
        .select()
        .eq('is_active', true)
        .gte('event_date', AppDateUtils.formatIsoDate(monthStart))
        .order('event_date', ascending: true)
        .order('start_time', ascending: true);

    return (response as List<dynamic>)
        .map((e) => ScheduledEvent.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Suscribe un canal Realtime de Supabase para sincronizar automáticamente
  /// cualquier alta, edición o eliminación hecha por un supervisor en la Web.
  static RealtimeChannel subscribeToChanges(VoidCallback onChanged) {
    final channel = _client.channel('public:scheduled_events_sync');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'scheduled_events',
          callback: (_) => onChanged(),
        )
        .subscribe();
    return channel;
  }

  static Future<void> unsubscribe(RealtimeChannel channel) async {
    try {
      await _client.removeChannel(channel);
    } catch (e) {
      debugPrint('SupabaseScheduledEventsService: Error cerrando canal: $e');
    }
  }
}
