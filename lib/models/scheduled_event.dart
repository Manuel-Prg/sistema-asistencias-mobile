/// Evento o actividad programada por un supervisor en el calendario institucional.
class ScheduledEvent {
  final String id;
  final String title;
  final String? description;
  final DateTime eventDate;
  final String? startTime;
  final String? endTime;
  final String? location;
  final String category;
  final bool isDoubleHours;
  final bool isActive;
  final DateTime? createdAt;

  const ScheduledEvent({
    required this.id,
    required this.title,
    this.description,
    required this.eventDate,
    this.startTime,
    this.endTime,
    this.location,
    this.category = 'evento',
    this.isDoubleHours = true,
    this.isActive = true,
    this.createdAt,
  });

  /// Rango horario legible ("11:00 - 14:00") o null si no se especificó.
  String? get formattedTimeRange {
    final s = _trimSeconds(startTime);
    final e = _trimSeconds(endTime);
    if (s != null && e != null) return '$s - $e';
    if (s != null) return s;
    return null;
  }

  static String? _trimSeconds(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    return trimmed.length >= 5 ? trimmed.substring(0, 5) : trimmed;
  }

  /// Clave normalizada de fecha local ("YYYY-MM-DD") para agrupar en calendario.
  String get dateKey {
    final y = eventDate.year.toString().padLeft(4, '0');
    final m = eventDate.month.toString().padLeft(2, '0');
    final d = eventDate.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  factory ScheduledEvent.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['event_date'] as String? ?? '').trim();
    DateTime parsedDate;
    if (rawDate.length >= 10) {
      final parts = rawDate.substring(0, 10).split('-');
      parsedDate = DateTime(
        int.tryParse(parts[0]) ?? DateTime.now().year,
        parts.length > 1 ? (int.tryParse(parts[1]) ?? 1) : 1,
        parts.length > 2 ? (int.tryParse(parts[2]) ?? 1) : 1,
      );
    } else {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }

    return ScheduledEvent(
      id: json['id'].toString(),
      title: (json['title'] as String? ?? 'Actividad').trim(),
      description: (json['description'] as String?)?.trim(),
      eventDate: parsedDate,
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      location: (json['location'] as String?)?.trim(),
      category: (json['category'] as String? ?? 'evento').trim().toLowerCase(),
      isDoubleHours: json['is_double_hours'] as bool? ?? true,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
