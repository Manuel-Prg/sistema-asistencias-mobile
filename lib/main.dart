import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'core/constants/app_constants.dart';
import 'core/constants/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/color_theme_provider.dart';
import 'providers/glass_settings_provider.dart';
import 'providers/shared_preferences_provider.dart';
import 'providers/theme_provider.dart';
import 'services/device_performance_service.dart';
import 'services/report_notification_service.dart';
import 'views/auth/forgot_password_view.dart';
import 'views/auth/login_view.dart';
import 'views/common/app_splash_loading_view.dart';
import 'views/navigation/main_navigation_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Precargar en paralelo preferencias, nivel de hardware, localización y Supabase
  // para que el primer frame resuelva el tema y estilo visual de forma síncrona
  // (sin destellos ni reconstrucciones múltiples de MaterialApp).
  final startupResults = await Future.wait([
    SharedPreferences.getInstance(),
    DevicePerformanceService.getDevicePerformance(),
    initializeDateFormatting('es_MX', null),
    Supabase.initialize(
      url: SupabaseConfig.url,
      // ignore: deprecated_member_use
      anonKey: SupabaseConfig.anonKey,
    ),
  ]);

  final prefs = startupResults[0] as SharedPreferences;
  final perf = startupResults[1] as DevicePerformanceInfo;

  // Acotar el caché de imágenes decodificadas según el hardware detectado
  // (evita cierres OOM en gama baja desde el primer frame).
  perf.applyImageCacheLimits();

  // Inicializar notificaciones y zonas horarias en segundo plano sin bloquear el
  // primer frame; cada método público del servicio espera automáticamente a que termine.
  unawaited(ReportNotificationService.initialize());

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const SistemaAsistenciaApp(),
    ),
  );
}

class SistemaAsistenciaApp extends ConsumerWidget {
  const SistemaAsistenciaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final colorPalette = ref.watch(colorThemeProvider);
    final isMaterial3 = ref.watch(
      glassSettingsProvider.select((s) => s.isMaterial3),
    );
    final useSystemFont = ref.watch(
      glassSettingsProvider.select((s) => s.useSystemFont),
    );

    AppTheme.setUseSystemFont(useSystemFont);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getThemeWithPalette(
        AppTheme.lightTheme,
        colorPalette,
        isDark: false,
        isMaterial3: isMaterial3,
      ),
      darkTheme: AppTheme.getThemeWithPalette(
        AppTheme.darkTheme,
        colorPalette,
        isDark: true,
        isMaterial3: isMaterial3,
      ),
      themeMode: themeMode,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es', 'MX'), Locale('es', '')],
      home: const _AppHome(),
    );
  }
}

/// Aísla los cambios de autenticación fuera de `MaterialApp` y escucha solo los
/// campos que alteran la ruta raíz, evitando reconstruir toda la app al cambiar
/// nombre, avatar, estados de carga o errores de login.
class _AppHome extends ConsumerWidget {
  const _AppHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeState = ref.watch(
      authProvider.select(
        (a) => (
          showSplash: a.isLoading && !a.isInitialCheckDone,
          isPasswordRecovery: a.isPasswordRecovery,
          isAuthenticated: a.isAuthenticated,
          recoveryEmail: a.isPasswordRecovery ? a.user?.email : null,
        ),
      ),
    );

    final Widget targetWidget;
    final String targetKey;

    if (routeState.showSplash) {
      targetWidget = const AppSplashLoadingView();
      targetKey = 'splash';
    } else if (routeState.isPasswordRecovery) {
      targetWidget = ForgotPasswordView(
        isDeepLinkRecovery: true,
        initialEmail: routeState.recoveryEmail,
      );
      targetKey = 'password_recovery';
    } else if (routeState.isAuthenticated) {
      targetWidget = const MainNavigationView();
      targetKey = 'main_navigation';
    } else {
      targetWidget = const LoginView();
      targetKey = 'login';
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 550),
      switchInCurve: Curves.easeInOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(opacity: animation, child: child);
      },
      child: KeyedSubtree(key: ValueKey(targetKey), child: targetWidget),
    );
  }
}
