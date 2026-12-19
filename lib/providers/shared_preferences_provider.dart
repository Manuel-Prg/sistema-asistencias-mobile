import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Instancia de [SharedPreferences] precargada en `main()` antes de `runApp`.
///
/// Permite que los Notifiers de preferencias visuales (tema, paleta, estilo
/// de vidrio, barra de progreso) resuelvan su estado de forma **síncrona** en
/// el primer frame, evitando:
/// - Reconstruir `MaterialApp` y regenerar ambos `ThemeData` 3–4 veces tras
///   el arranque (una por cada preferencia cargada de forma asíncrona).
/// - Destellos visuales (tema claro → oscuro, paleta por defecto → elegida).
/// - Pintar Liquid Glass en equipos de gama baja antes de cambiar a Material 3.
///
/// Vale `null` cuando no se sobrescribe (p. ej. en pruebas); en ese caso los
/// Notifiers recurren a su carga asíncrona habitual.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);
