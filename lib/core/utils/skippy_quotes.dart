import '../../models/completion_estimate.dart';

class SkippyQuotes {
  SkippyQuotes._();

  static const Map<String, List<String>> _nutyQuotesByType = {
    'servicio_social': [
      "¡Bum-bum-be-dum-bum! Aquí tu camarada Nuty reportando: Protocolo 'Servicio Social' al 100%. Has derrotado a la burocracia interestelar. Mi procesador detecta 0% de pendientes.",
      "¡Alerta de Nuty! 480 horas absorbidas. Nivel de resistencia a sellos y firmas: Modo Leyenda. Te ganaste el descanso eterno, choom.",
      "¡Logro desbloqueado con Nuty! 'Libertad Condicional del Servicio Social'. Tus puntos de tu avance curricular aumentaron, ¡Felicidades!",
      "Diagnóstico de mi ciber-visor: Servicio concluido. Ya no tendrás que dar más recorridos. ¡Estoy muy orgulloso de ti, colega!",
    ],
    'practicas': [
      "¡Bum-bum-be-dum-bum! Nuty confirma: Horas de Prácticas al 100%. Sobreviviste a las juntas que debieron ser correos sin perder un solo circuito cerebral.",
      "Reporte de Nuty: Ya no tienes que fingir que dominas todos los temas de CUA, ¡Misión cumplida, colega!",
      "Cálculos de mi brazo biónico listos: Experiencia laboral acumulada con honores. ¡Has escapado del reino de las prácticas con vida!",
      "¡Nuty autoriza tu graduación de prácticas! Saliste del laberinto corporativo invicto. Que la red proteja tu currículum allá afuera.",
    ],
    'convenio_dual': [
      "¡Bum-bum-be-dum-bum! Nuty analizando telemetría: Estudiar y trabajar al mismo tiempo desafía la física cuántica. Eres oficialmente un Cyborg Multitarea.",
      "Aviso de Nuty: Sincronización aula-empresa al 100%. Tu batería necesita 72 horas de recarga inmediata, pero el mérito es legendario.",
      "¡Atención usuario! Convenio Dual completado. Demostraste aguante de grado militar. Ahora ve por ese título antes de que se sobrecaliente mi procesador.",
    ],
  };

  static const List<String> _defaultNutyQuotes = [
    "¡Bum-bum-be-dum-bum! Nuty reporta 100% de horas cumplidas. Protocolo de asistencia finalizado con éxito. ¡Eres libre, choom!",
    "Diagnóstico de Nuty: Todas tus horas registradas en la red con éxito total. ¡Festeja con estilo!",
  ];

  static const List<String> nutyBajaWarningQuotes = [
    "¡Bum-bum-be-dum-bum! ¡Alerta roja de Nuty! Mi procesador detecta 3 faltas injustificadas acumuladas (protocolo de baja inminente). Tu expediente está al borde de ser desconectado de la red. ¡Repórtate de inmediato con un supervisor antes de que revoquen tu registro!",
    "¡Diagnóstico crítico de mi ciber-visor! Has alcanzado 3 faltas sin justificar. En lenguaje binario esto se llama 'Peligro Máximo de Baja'. Corre con un supervisor a entregar tus justificantes, colega.",
    "¡Telemetría en nivel crítico! Nuty informa: Límite de 3 faltas alcanzado. La directiva académica marca baja inminente. Habla con un supervisor antes de que el sistema congele tus horas.",
    "¡Bum-bum-be-dum-bum! Nuty al habla: Llegaste a las 3 faltas permitidas. Mi algoritmo dice que estás a un milisegundo de la baja definitiva. ¡Contacta a tu supervisor ahora mismo!",
  ];

  static const Map<int, List<String>> nutyFaltaWarningQuotes = {
    1: [
      "¡Aviso de Nuty! Acumulaste 3 retardos sin justificar, lo que equivale a tu 1ra Falta. Recuerda: con 3 faltas se procede a trámite de baja.",
      "Diagnóstico de Nuty: 3 retardos se han convertido en 1 falta injustificada. Si tienes justificantes, repórtate con tu supervisor.",
    ],
    2: [
      "¡Alerta amarilla de Nuty! Acumulas 2 faltas injustificadas (6 retardos). Estás a una sola falta de que el sistema proceda con tu baja.",
      "¡Telemetría en riesgo! Llevas 2 faltas sin justificar. Tu margen de maniobra es mínimo. ¡Ponte las pilas con la puntualidad!",
    ],
  };

  // ─── Frases de Nuty para Llenado de Reporte Mensual (Días hábiles 1 a 5) ───

  static const Map<int, String> nutyStartOfMonthTitles = {
    1: "Nuty: ¡Toca llenar tu reporte! 📝",
    2: "Nuty: Reporte mensual pendiente 📋",
    3: "Nuty: Mitad de plazo del reporte ⏳",
    4: "Nuty: ¡Solo 2 días para tu reporte! ⚠️",
    5: "🚨 Nuty: ¡ÚLTIMO DÍA HÁBIL del reporte!",
  };

  static const Map<int, String> nutyStartOfMonthBodies = {
    1: "Día 1 de 5. Llena tu reporte mensual a tiempo, choom.",
    2: "Día 2 de 5. No lo postergues: completa tu reporte mensual.",
    3: "Día 3 de 5 hábiles. Dedica 2 min a llenar tu reporte mensual.",
    4: "Día 4 de 5. El plazo expira pronto: llena tu reporte hoy.",
    5: "Día 5 de 5. ¡Hoy es el último día hábil para llenar tu reporte!",
  };

  // ─── Frases de Nuty para Subida de Reporte a Plataforma (Fin de mes) ────────

  static const Map<int, String> nutyEndOfMonthTitles = {
    3: "Nuty: Sube tu reporte a la plataforma 📤",
    2: "Nuty: ¡Solo 2 días! Sube tu reporte 📑",
    1: "🚨 Nuty: ¡HOY CIERRA PLATAFORMA!",
  };

  static const Map<int, String> nutyEndOfMonthBodies = {
    3: "Quedan 3 días de mes. Ten listo tu reporte para la plataforma.",
    2: "Quedan 2 días. Sube tu reporte firmado a la plataforma hoy.",
    1: "Último día hábil del mes. Sube tu reporte a la plataforma ahora.",
  };

  // ─── Frases de Nuty para Tolerancia de Entrada (15 minutos) ───────────────

  static const List<String> nutyEntryToleranceTitles = [
    "⏰ ¡Tolerancia de 15 min superada!",
    "⚠️ Nuty: ¿Aún no registras tu entrada?",
    "🚨 ¡Alerta de Asistencia de Nuty!",
  ];

  static const List<String> nutyEntryToleranceBodies = [
    "Han pasado 15 minutos de tu horario de entrada. ¡Checa ahora en la app para evitar un retardo o falta!",
    "Tu hora de entrada ya superó los 15 min de tolerancia. Abre la app y registra tu asistencia de inmediato.",
    "¡Ojo! El margen de tolerancia de 15 min ha expirado. Checa tu entrada para mantener tu récord limpio.",
  ];

  static int hashCodeString(String input) {
    int hash = 0;
    for (int i = 0; i < input.length; i++) {
      hash = (hash << 5) - hash + input.codeUnitAt(i);
      hash &= 0xFFFFFFFF;
    }
    return hash.abs();
  }

  /// Frase determinista al completar el 100% de horas
  static String getCompletedQuote(String studentType, [String? studentId]) {
    final pool = _nutyQuotesByType[studentType] ?? _defaultNutyQuotes;
    final index = studentId != null
        ? (hashCodeString(studentId) % pool.length)
        : 0;
    return pool[index];
  }

  /// Frase determinista al acumular 3 faltas (Alerta de Baja)
  static String getBajaQuote([String? studentId]) {
    final pool = nutyBajaWarningQuotes;
    final index = studentId != null
        ? (hashCodeString(studentId) % pool.length)
        : 0;
    return pool[index];
  }

  /// Frase determinista para advertencia de 1ra o 2da falta
  static String getFaltaWarningQuote(int faltaNumber, [String? studentId]) {
    final pool =
        nutyFaltaWarningQuotes[faltaNumber] ?? nutyFaltaWarningQuotes[1]!;
    final index = studentId != null
        ? (hashCodeString(studentId) % pool.length)
        : 0;
    return pool[index];
  }

  /// Título de notificación estilo Nuty para los primeros 5 días hábiles
  static String getStartOfMonthTitle(int businessDayNumber) {
    return nutyStartOfMonthTitles[businessDayNumber] ??
        "¡Bum-bum-be-dum-bum! Nuty al habla 📝";
  }

  /// Mensaje de notificación estilo Nuty para los primeros 5 días hábiles
  static String getStartOfMonthBody(int businessDayNumber) {
    return nutyStartOfMonthBodies[businessDayNumber] ??
        "Nuty te recuerda que debes rellenar tu reporte mensual en estos primeros días hábiles.";
  }

  /// Título de notificación de Nuty cuando transcurren 15 min de tolerancia de entrada
  static String getEntryToleranceTitle([int variant = 0]) {
    final index = variant % nutyEntryToleranceTitles.length;
    return nutyEntryToleranceTitles[index];
  }

  /// Mensaje de notificación de Nuty cuando transcurren 15 min de tolerancia de entrada
  static String getEntryToleranceBody({String? scheduledStart, int variant = 0}) {
    if (scheduledStart != null && scheduledStart.isNotEmpty) {
      return "Nuty al habla: Tu entrada era a las $scheduledStart y han pasado 15 min. ¡Registra tu asistencia ahora en la app para evitar un retardo!";
    }
    final index = variant % nutyEntryToleranceBodies.length;
    return nutyEntryToleranceBodies[index];
  }

  /// Mensaje motivacional según el porcentaje de avance del alumno (0 a <100%).
  /// Rota suavemente según el alumno y el día para sentirse fresco sin parpadear.
  static String getProgressMotivation(double percentage, [String? studentId]) {
    final List<String> pool;
    if (percentage <= 0) {
      pool = const [
        '¡Todo gran recorrido empieza con tu primera hora! Marca tu entrada y arranca con todo.',
        'Tu meta te espera: registra tu primer turno hoy y comienza a sumar horas.',
      ];
    } else if (percentage < 25) {
      pool = const [
        '¡Buen comienzo! Cada turno suma y ya estás construyendo tu meta paso a paso.',
        '¡Excelente arranque! Mantén el ritmo constante y verás cómo avanzan esas horas.',
        'Paso firme desde el inicio: tu constancia de hoy es tu liberación de mañana.',
      ];
    } else if (percentage < 50) {
      pool = const [
        '¡Ya superaste el primer cuarto! Tu constancia se nota, sigue con ese ritmo.',
        '¡Gran avance! Vas tomando muy buen paso rumbo a la mitad del camino.',
        'Cada asistencia cuenta y ya llevas una gran base acumulada. ¡Sigue así!',
      ];
    } else if (percentage < 75) {
      pool = const [
        '¡Ya pasaste la mitad de tu meta! Lo más pesado ya quedó atrás, ¡tú puedes!',
        '¡Mitad superada! Cada turno te acerca más a tu carta de liberación.',
        'Más del 50% completado: tu disciplina está marcando la diferencia.',
      ];
    } else if (percentage < 90) {
      pool = const [
        '¡Recta final! Ya llevas más de tres cuartas partes, ¡no bajes el ritmo!',
        '¡Casi lo logras! Tu esfuerzo está dando frutos y cada vez falta menos.',
        '¡Imparable! Estás entrando al último tramo de tu meta de horas.',
      ];
    } else {
      pool = const [
        '¡A un paso de la meta! Estás a nada de completar el 100%, ¡último empujón!',
        '¡Ya casi cruzas la meta! Unas horas más y desbloqueas tu liberación.',
        '¡Últimos turnos! Nuty ya está preparando el confeti para tu 100%.',
      ];
    }

    final daySeed = DateTime.now().day;
    final seed = (studentId != null ? hashCodeString(studentId) : 0) + daySeed;
    return pool[seed % pool.length];
  }

  /// Título de notificación estilo Nuty para fin de mes
  /// [remainingDays]: 3 = antepenúltimo día hábil, 2 = penúltimo, 1 = último día hábil
  static String getEndOfMonthTitle(int remainingDays) {
    return nutyEndOfMonthTitles[remainingDays] ??
        "Nuty te recuerda: Cierre de mes 📤";
  }

  /// Mensaje de notificación estilo Nuty para fin de mes
  static String getEndOfMonthBody(int remainingDays) {
    return nutyEndOfMonthBodies[remainingDays] ??
        "Nuty te recuerda subir tu reporte firmado a la plataforma de la universidad antes de que termine el mes.";
  }

  // ─── Frases de Nuty para Diagnóstico de Ritmo y Tiempo Restante ───────────

  static const List<String> nutyPaceOnTrackQuotes = [
    "¡Bum-bum-be-dum-bum! Telemetría en verde: vas justo acorde a tus tiempos, choom. Mantén este paso y tu carta de liberación llega puntual.",
    "Mi ciber-visor confirma sincronización óptima. Tus horas y tu calendario van en armonía perfecta; ¡no sueltes ese ritmo, colega!",
    "Diagnóstico de Nuty: velocidad de crucero detectada. Estás cumpliendo según lo planeado y tu avance va viento en popa.",
    "¡Excelente cadencia! Mi procesador proyecta un cierre limpio y sin contratiempos. Sigue asistiendo así y terminarás en tiempo y forma.",
  ];

  static const List<String> nutyPaceNeedsAdjustmentQuotes = [
    "¡Ojo, choom! Nuty detecta ligera turbulencia en tu cronograma. Necesitas ajustarte un poco más: suma horas o cuida tu asistencia para no alargar tu salida.",
    "Alerta amarilla en mi ciber-visor: vas algo justo con tus tiempos. Con un día extra en tu horario o turnos más constantes recuperas el control rápido.",
    "Telemetría en revisión: a este paso terminarás algo apretado. Ajusta tu horario semanal o aprieta el paso en tus asistencias, colega.",
    "¡Bum-bum-be-dum-bum! Mi algoritmo sugiere un ajuste de tuercas: todavía estás a tiempo de corregir el rumbo antes de atrasarte de más.",
  ];

  static const List<String> nutyPaceFallingBehindQuotes = [
    "¡Bum-bum-be-dum-bum! ¡Alerta roja de Nuty! Mi procesador detecta que vas muy atrasado con tus tiempos. ¡A este ritmo tu liberación se irá hasta el próximo siglo, choom!",
    "¡Diagnóstico crítico en mi ciber-visor! Tu ritmo actual está muy por debajo de lo necesario. Agrega más días a tu horario y cumple tus turnos completos ya, colega.",
    "¡Emergencia en la telemetría! Vas mal con tus tiempos acumulados. Si no ajustas tu calendario y tu constancia de inmediato, te costará mucho cerrar tus horas.",
    "Nuty en modo alarma: tus horas avanzan a paso de tortuga analógica. Reorganiza tu horario semanal y retoma el ritmo antes de que se complique tu trámite.",
  ];

  static const List<String> nutyPaceInsufficientDataQuotes = [
    "¡Bum-bum-be-dum-bum! Nuty no puede activar su radar temporal sin coordenadas. Agrega tus días en la pestaña Horario para decirte cómo vas.",
    "Mi ciber-visor está en blanco, choom. Configura tu horario semanal y te calculo al instante si vas acorde a tus tiempos o necesitas acelerar.",
  ];

  /// Frase de Nuty según el diagnóstico de ritmo del estudiante.
  /// Rota deterministamente por alumno y día del mes para mantenerse fresca sin parpadear.
  static String getPaceEstimateQuote(
    PaceHealthStatus status, {
    String? studentId,
    String? studentType,
    DateTime? now,
  }) {
    if (status == PaceHealthStatus.completed) {
      return getCompletedQuote(studentType ?? 'servicio_social', studentId);
    }

    final List<String> pool;
    switch (status) {
      case PaceHealthStatus.onTrack:
        pool = nutyPaceOnTrackQuotes;
        break;
      case PaceHealthStatus.needsAdjustment:
        pool = nutyPaceNeedsAdjustmentQuotes;
        break;
      case PaceHealthStatus.fallingBehind:
        pool = nutyPaceFallingBehindQuotes;
        break;
      case PaceHealthStatus.insufficientData:
        pool = nutyPaceInsufficientDataQuotes;
        break;
      case PaceHealthStatus.completed:
        pool = _defaultNutyQuotes;
        break;
    }

    final daySeed = (now ?? DateTime.now()).day;
    final idSeed = studentId != null && studentId.isNotEmpty
        ? hashCodeString(studentId)
        : 0;
    return pool[(idSeed + daySeed) % pool.length];
  }
}
