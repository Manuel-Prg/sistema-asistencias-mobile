/// Fuente de datos utilizada para calcular la estimación de término.
enum EstimationSource {
  /// Combina el horario semanal pactado con el ritmo real del historial.
  scheduleAndHistory,

  /// Basado únicamente en el horario semanal (historial insuficiente).
  scheduleOnly,

  /// Basado únicamente en el historial de asistencias (sin horario activo).
  historyOnly,

  /// El estudiante ya completó el 100% de sus horas requeridas.
  completed,

  /// No hay días configurados en el horario ni suficiente historial.
  insufficientData,
}

/// Evaluación del ritmo actual del alumno respecto a su programa y horario.
enum PaceHealthStatus {
  /// Cumple su horario y avanza en un plazo saludable para su programa.
  onTrack,

  /// Va ligeramente retrasado o con horario justo; conviene apretar el paso.
  needsAdjustment,

  /// Su ritmo real o carga semanal está muy por debajo de lo esperado.
  fallingBehind,

  /// Ya completó el 100% de sus horas requeridas.
  completed,

  /// Aún no hay días configurados ni historial suficiente para diagnosticar.
  insufficientData,
}

/// Metadatos y respaldo de horas requeridas por tipo de programa.
class ProgramRequirement {
  final String typeKey;
  final String label;
  final double defaultRequiredHours;
  final int recommendedMaxMonths;

  const ProgramRequirement({
    required this.typeKey,
    required this.label,
    required this.defaultRequiredHours,
    required this.recommendedMaxMonths,
  });

  static const ProgramRequirement servicioSocial = ProgramRequirement(
    typeKey: 'servicio_social',
    label: 'Servicio Social',
    defaultRequiredHours: 480.0,
    recommendedMaxMonths: 12,
  );

  static const ProgramRequirement practicas = ProgramRequirement(
    typeKey: 'practicas',
    label: 'Prácticas Profesionales',
    defaultRequiredHours: 240.0,
    recommendedMaxMonths: 6,
  );

  static const ProgramRequirement convenioDual = ProgramRequirement(
    typeKey: 'convenio_dual',
    label: 'Convenio Dual',
    defaultRequiredHours: 480.0,
    recommendedMaxMonths: 12,
  );

  /// Resuelve los metadatos oficiales del programa según `student.studentType`.
  static ProgramRequirement fromStudentType(String rawType) {
    final normalized = rawType.trim().toLowerCase();
    switch (normalized) {
      case 'servicio_social':
        return servicioSocial;
      case 'practicas':
      case 'practicas_profesionales':
        return practicas;
      case 'convenio_dual':
        return convenioDual;
      default:
        return ProgramRequirement(
          typeKey: normalized,
          label: rawType.trim().isEmpty ? 'Servicio Social' : rawType.trim(),
          defaultRequiredHours: 480.0,
          recommendedMaxMonths: 12,
        );
    }
  }
}

/// Resultado estructurado del tiempo estimado para completar las horas
/// del programa del estudiante (meses, días y horas).
class CompletionEstimate {
  final String studentId;
  final String studentType;
  final String programLabel;
  final double requiredHours;
  final double accumulatedHours;
  final double remainingHours;
  final int months;
  final int days;
  final double hours;
  final DateTime? estimatedCompletionDate;
  final int estimatedRemainingSessions;
  final double scheduledWeeklyHours;
  final int scheduledDaysPerWeek;
  final double effectiveWeeklyHours;
  final double? historicalAverageSessionHours;
  final double? attendanceConsistency;
  final double paceMultiplier;
  final int validHistorySessions;
  final int holidaysSkipped;
  final EstimationSource source;
  final PaceHealthStatus paceStatus;

  const CompletionEstimate({
    this.studentId = '',
    required this.studentType,
    required this.programLabel,
    required this.requiredHours,
    required this.accumulatedHours,
    required this.remainingHours,
    required this.months,
    required this.days,
    required this.hours,
    required this.estimatedCompletionDate,
    required this.estimatedRemainingSessions,
    required this.scheduledWeeklyHours,
    required this.scheduledDaysPerWeek,
    required this.effectiveWeeklyHours,
    required this.historicalAverageSessionHours,
    required this.attendanceConsistency,
    required this.paceMultiplier,
    required this.validHistorySessions,
    required this.holidaysSkipped,
    required this.source,
    this.paceStatus = PaceHealthStatus.onTrack,
  });

  bool get isCompleted => source == EstimationSource.completed;

  bool get hasEstimate => source != EstimationSource.insufficientData;

  bool get usesHistoryAdjustment =>
      source == EstimationSource.scheduleAndHistory ||
      source == EstimationSource.historyOnly;

  /// Etiqueta corta de la fuente del cálculo para mostrar en insignia.
  String get sourceLabel {
    switch (source) {
      case EstimationSource.scheduleAndHistory:
        return 'Horario + Historial';
      case EstimationSource.scheduleOnly:
        return 'Según horario';
      case EstimationSource.historyOnly:
        return 'Según historial';
      case EstimationSource.completed:
        return 'Completado';
      case EstimationSource.insufficientData:
        return 'Sin horario';
    }
  }

  /// Diagnóstico corto del ritmo actual del alumno.
  String get paceStatusLabel {
    switch (paceStatus) {
      case PaceHealthStatus.onTrack:
        return 'Vas acorde a tus tiempos';
      case PaceHealthStatus.needsAdjustment:
        return 'Necesitas ajustarte más';
      case PaceHealthStatus.fallingBehind:
        return 'Vas mal con tus tiempos';
      case PaceHealthStatus.completed:
        return '¡Meta completada!';
      case PaceHealthStatus.insufficientData:
        return 'Configura tu horario';
    }
  }

  /// Formato compacto de horas (sin decimales innecesarios, p. ej. "3" o "2.5").
  String get formattedHoursValue => formatHoursNumber(hours);

  /// Texto legible completo, p. ej.: "2 meses, 14 días y 3 hrs".
  String get formattedDuration {
    if (isCompleted) return '0 meses, 0 días y 0 hrs';
    if (!hasEstimate) return 'Sin datos suficientes';

    final parts = <String>[];
    if (months > 0) {
      parts.add('$months ${months == 1 ? 'mes' : 'meses'}');
    }
    if (days > 0) {
      parts.add('$days ${days == 1 ? 'día' : 'días'}');
    }
    if (hours > 0 || parts.isEmpty) {
      final hStr = formatHoursNumber(hours);
      parts.add('$hStr ${hours == 1.0 ? 'hora' : 'horas'}');
    }

    if (parts.length == 1) return parts.first;
    if (parts.length == 2) return '${parts[0]} y ${parts[1]}';
    return '${parts[0]}, ${parts[1]} y ${parts[2]}';
  }

  static String formatHoursNumber(double value) {
    final rounded = (value * 10).round() / 10.0;
    if ((rounded - rounded.roundToDouble()).abs() < 0.05) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(1);
  }
}
