/// Estado individual de cada punto en la bitácora del Laboratorio Azul:
/// - [done]: ✓ Realizado
/// - [pendingAfternoon]: – Pendiente para que lo realice el turno vespertino
/// - [notDone]: ✗ No se realizó por alguna razón
enum BlueLabItemStatus {
  done('done', '✓', 'Realizado'),
  pendingAfternoon('pending_afternoon', '–', 'Turno tarde'),
  notDone('not_done', '✗', 'No se hizo');

  final String dbValue;
  final String symbol;
  final String shortLabel;

  const BlueLabItemStatus(this.dbValue, this.symbol, this.shortLabel);
}

/// Estado general calculado para notificaciones en el Dashboard Web de supervisores.
enum BlueLabOverallStatus {
  optimo('optimo', 'El laboratorio azul quedó en condiciones óptimas'),
  pendiente('pendiente', 'Quedaron actividades pendientes para el turno vespertino'),
  sucio('sucio', 'El laboratorio quedó sucio o con actividades sin realizar'),
  sinReporte('sin_reporte', 'No se reportó cómo quedó el laboratorio');

  final String dbValue;
  final String dashboardMessage;

  const BlueLabOverallStatus(this.dbValue, this.dashboardMessage);
}

class BlueLabChecklistItem {
  final String key;
  final String label;

  const BlueLabChecklistItem({required this.key, required this.label});
}

class BlueLabLogSubmission {
  final Map<String, BlueLabItemStatus> answers;
  final String observations;
  final bool skipped;

  const BlueLabLogSubmission({
    this.answers = const {},
    this.observations = '',
    this.skipped = false,
  });

  BlueLabOverallStatus get overallStatus =>
      BlueLabLog.computeOverallStatus(answers, skipped: skipped);

  Map<String, String> get checklistJson => {
    for (final entry in answers.entries) entry.key: entry.value.dbValue,
  };
}

class BlueLabLog {
  BlueLabLog._();

  /// Ítems oficiales aprobados de la Bitácora de uso y limpieza del Laboratorio Azul.
  static const List<BlueLabChecklistItem> checklistItems = [
    BlueLabChecklistItem(
      key: 'no_tour_clean',
      label: 'No hubo recorrido, el laboratorio permanece limpio',
    ),
    BlueLabChecklistItem(
      key: 'washed_glassware',
      label: 'Lavé probetas y vasos de precipitados y los dejé secando',
    ),
    BlueLabChecklistItem(
      key: 'clay_drying',
      label: 'Dejé la plastilina secando fuera del agua',
    ),
    BlueLabChecklistItem(
      key: 'oil_funnel',
      label: 'Dejé proceso de separación de aceite con embudo',
    ),
    BlueLabChecklistItem(
      key: 'ink_strips',
      label: 'Hice 3 tiras de papel con tinta en las puntas',
    ),
  ];

  /// Determina si la sala registrada requiere llenar la bitácora del Laboratorio Azul
  /// al momento de registrar la salida (`Sala 1` o `Todas`).
  static bool requiresLabLog(String? room) {
    if (room == null) return false;
    final normalized = room.trim().toLowerCase();
    return normalized == 'sala 1' || normalized == 'todas';
  }

  /// Calcula el estado general del laboratorio a partir de las respuestas marcadas.
  static BlueLabOverallStatus computeOverallStatus(
    Map<String, BlueLabItemStatus> answers, {
    bool skipped = false,
  }) {
    if (skipped || answers.isEmpty) {
      return BlueLabOverallStatus.sinReporte;
    }

    final values = answers.values;
    if (values.any((s) => s == BlueLabItemStatus.notDone)) {
      return BlueLabOverallStatus.sucio;
    }
    if (values.any((s) => s == BlueLabItemStatus.pendingAfternoon)) {
      return BlueLabOverallStatus.pendiente;
    }
    return BlueLabOverallStatus.optimo;
  }
}
