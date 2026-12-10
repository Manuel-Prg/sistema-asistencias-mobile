import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sistema_asistencia_mobile/models/completion_estimate.dart';
import 'package:sistema_asistencia_mobile/providers/completion_estimate_provider.dart';
import 'package:sistema_asistencia_mobile/providers/glass_settings_provider.dart';
import 'package:sistema_asistencia_mobile/providers/schedule_provider.dart';
import 'package:sistema_asistencia_mobile/views/student/widgets/completion_estimate_card.dart';

class _FakeGlassSettingsNotifier extends GlassSettingsNotifier {
  @override
  GlassSettings build() =>
      const GlassSettings(visualStyle: AppVisualStyle.material3);
}

class _FakeScheduleNotifier extends ScheduleNotifier {
  @override
  ScheduleState build() => ScheduleState(isLoading: false);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es_MX', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapWithApp(CompletionEstimate estimate) {
    return ProviderScope(
      overrides: [
        glassSettingsProvider.overrideWith(_FakeGlassSettingsNotifier.new),
        scheduleProvider.overrideWith(_FakeScheduleNotifier.new),
        completionEstimateProvider.overrideWithValue(estimate),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: CompletionEstimateCard(),
          ),
        ),
      ),
    );
  }

  testWidgets('muestra meses, días, horas y desglose expandible', (
    WidgetTester tester,
  ) async {
    final estimate = CompletionEstimate(
      studentType: 'servicio_social',
      programLabel: 'Servicio Social',
      requiredHours: 480.0,
      accumulatedHours: 200.0,
      remainingHours: 280.0,
      months: 5,
      days: 14,
      hours: 2.5,
      estimatedCompletionDate: DateTime(2027, 3, 22),
      estimatedRemainingSessions: 70,
      scheduledWeeklyHours: 12.0,
      scheduledDaysPerWeek: 3,
      effectiveWeeklyHours: 10.8,
      historicalAverageSessionHours: 3.6,
      attendanceConsistency: 0.90,
      paceMultiplier: 0.90,
      validHistorySessions: 12,
      holidaysSkipped: 2,
      source: EstimationSource.scheduleAndHistory,
      paceStatus: PaceHealthStatus.onTrack,
    );

    await tester.pumpWidget(wrapWithApp(estimate));
    await tester.pumpAndSettle();

    expect(find.text('Tiempo estimado'), findsOneWidget);
    expect(find.text('Horario + Historial'), findsOneWidget);
    expect(find.text('Vas acorde a tus tiempos'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Meses'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('Días'), findsOneWidget);
    expect(find.text('2.5'), findsOneWidget);
    expect(find.text('Horas'), findsOneWidget);
    expect(find.text('~70 sesiones'), findsOneWidget);

    // Expandir detalle
    await tester.tap(find.text('Ver detalle'));
    await tester.pumpAndSettle();

    expect(find.text('Ocultar detalle'), findsOneWidget);
    expect(find.text('90% sobre tu horario'), findsOneWidget);
    expect(find.text('2 feriados oficiales'), findsOneWidget);
  });

  testWidgets('muestra guía para configurar horario si no hay datos suficientes', (
    WidgetTester tester,
  ) async {
    const estimate = CompletionEstimate(
      studentType: 'convenio_dual',
      programLabel: 'Convenio Dual',
      requiredHours: 480.0,
      accumulatedHours: 0.0,
      remainingHours: 480.0,
      months: 0,
      days: 0,
      hours: 480.0,
      estimatedCompletionDate: null,
      estimatedRemainingSessions: 0,
      scheduledWeeklyHours: 0.0,
      scheduledDaysPerWeek: 0,
      effectiveWeeklyHours: 0.0,
      historicalAverageSessionHours: null,
      attendanceConsistency: null,
      paceMultiplier: 1.0,
      validHistorySessions: 0,
      holidaysSkipped: 0,
      source: EstimationSource.insufficientData,
      paceStatus: PaceHealthStatus.insufficientData,
    );

    await tester.pumpWidget(wrapWithApp(estimate));
    await tester.pumpAndSettle();

    expect(find.text('Sin horario'), findsOneWidget);
    expect(find.text('Configura tu horario'), findsOneWidget);
  });

  testWidgets('muestra alerta de Nuty cuando necesita ajustarse o va mal', (
    WidgetTester tester,
  ) async {
    final fallingEstimate = CompletionEstimate(
      studentId: 'student-alert',
      studentType: 'servicio_social',
      programLabel: 'Servicio Social',
      requiredHours: 480.0,
      accumulatedHours: 30.0,
      remainingHours: 450.0,
      months: 20,
      days: 4,
      hours: 3.0,
      estimatedCompletionDate: DateTime(2028, 8, 14),
      estimatedRemainingSessions: 150,
      scheduledWeeklyHours: 6.0,
      scheduledDaysPerWeek: 2,
      effectiveWeeklyHours: 4.5,
      historicalAverageSessionHours: 2.2,
      attendanceConsistency: 0.55,
      paceMultiplier: 0.55,
      validHistorySessions: 8,
      holidaysSkipped: 4,
      source: EstimationSource.scheduleAndHistory,
      paceStatus: PaceHealthStatus.fallingBehind,
    );

    await tester.pumpWidget(wrapWithApp(fallingEstimate));
    await tester.pumpAndSettle();

    expect(find.text('Vas mal con tus tiempos'), findsOneWidget);
  });

  testWidgets('muestra estado completado cuando ya alcanzó el 100%', (
    WidgetTester tester,
  ) async {
    final estimate = CompletionEstimate(
      studentType: 'practicas',
      programLabel: 'Prácticas Profesionales',
      requiredHours: 240.0,
      accumulatedHours: 240.0,
      remainingHours: 0.0,
      months: 0,
      days: 0,
      hours: 0.0,
      estimatedCompletionDate: DateTime(2026, 12, 10),
      estimatedRemainingSessions: 0,
      scheduledWeeklyHours: 12.0,
      scheduledDaysPerWeek: 3,
      effectiveWeeklyHours: 12.0,
      historicalAverageSessionHours: 4.0,
      attendanceConsistency: 1.0,
      paceMultiplier: 1.0,
      validHistorySessions: 60,
      holidaysSkipped: 0,
      source: EstimationSource.completed,
      paceStatus: PaceHealthStatus.completed,
    );

    await tester.pumpWidget(wrapWithApp(estimate));
    await tester.pumpAndSettle();

    expect(find.textContaining('Prácticas Profesionales'), findsOneWidget);
    expect(find.textContaining('Meta completada'), findsOneWidget);
  });
}
