import '../../models/completion_estimate.dart';

/// Evalúa si el ritmo actual del alumno va acorde a sus tiempos,
/// necesita ajustarse más o va mal respecto a su programa y horario.
class PaceHealthEvaluator {
  PaceHealthEvaluator._();

  static PaceHealthStatus evaluate({
    required double requiredHours,
    required double remainingHours,
    required int months,
    required int days,
    required double effectiveWeeklyHours,
    required double paceMultiplier,
    required EstimationSource source,
    required ProgramRequirement requirement,
  }) {
    final projectedMonths = months + (days / 30.0);
    final scale = requirement.defaultRequiredHours > 0
        ? (requiredHours / requirement.defaultRequiredHours)
        : 1.0;
    final maxComfortableMonths = (requirement.recommendedMaxMonths * scale)
        .clamp(4.0, 18.0);

    // 1. Señal de cumplimiento real vs horario pactado
    PaceHealthStatus historySignal = PaceHealthStatus.onTrack;
    if (source == EstimationSource.scheduleAndHistory) {
      if (paceMultiplier < 0.65) {
        historySignal = PaceHealthStatus.fallingBehind;
      } else if (paceMultiplier < 0.85) {
        historySignal = PaceHealthStatus.needsAdjustment;
      }
    }

    // 2. Señal de viabilidad del plazo y carga semanal
    PaceHealthStatus timelineSignal = PaceHealthStatus.onTrack;
    if (projectedMonths > maxComfortableMonths * 1.35 ||
        (remainingHours >= 40.0 && effectiveWeeklyHours < 5.0)) {
      timelineSignal = PaceHealthStatus.fallingBehind;
    } else if (projectedMonths > maxComfortableMonths ||
        (remainingHours >= 30.0 && effectiveWeeklyHours < 8.0)) {
      timelineSignal = PaceHealthStatus.needsAdjustment;
    }

    if (historySignal == PaceHealthStatus.fallingBehind ||
        timelineSignal == PaceHealthStatus.fallingBehind) {
      return PaceHealthStatus.fallingBehind;
    }
    if (historySignal == PaceHealthStatus.needsAdjustment ||
        timelineSignal == PaceHealthStatus.needsAdjustment) {
      return PaceHealthStatus.needsAdjustment;
    }
    return PaceHealthStatus.onTrack;
  }
}
