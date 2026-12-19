import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

/// Nivel de rendimiento del dispositivo según RAM, núcleos CPU y SDK Android:
/// - [low]: Equipos limitados (<= 4 GB RAM, Android Go, <= 4 núcleos o Android <= 10).
///   Activa Material 3 por defecto, desactiva animaciones decorativas infinitas y limita caché.
/// - [medium]: Equipos intermedios (~5–6 GB RAM, <= 6 núcleos o Android 11–12).
///   Aplica límites moderados de blur y caché de imágenes.
/// - [high]: Equipos de gama media-alta / alta (> 6 GB RAM, > 6 núcleos y Android 13+).
enum DevicePerformanceTier { low, medium, high }

/// Información de hardware del dispositivo para adaptar los efectos visuales,
/// animaciones, caché de imágenes y recomendar Material 3 en equipos limitados.
class DevicePerformanceInfo {
  final int totalRamMb;
  final bool isLowRamDevice;
  final int cpuCores;
  final int sdkInt;
  final bool isLowEndDevice;
  final DevicePerformanceTier tier;

  const DevicePerformanceInfo({
    required this.totalRamMb,
    required this.isLowRamDevice,
    required this.cpuCores,
    required this.sdkInt,
    required this.isLowEndDevice,
    DevicePerformanceTier? tier,
  }) : tier = tier ??
           (isLowEndDevice
               ? DevicePerformanceTier.low
               : DevicePerformanceTier.high);

  static const DevicePerformanceInfo standard = DevicePerformanceInfo(
    totalRamMb: 0,
    isLowRamDevice: false,
    cpuCores: 0,
    sdkInt: 0,
    isLowEndDevice: false,
    tier: DevicePerformanceTier.high,
  );

  /// Límite recomendado en bytes para `PaintingBinding.instance.imageCache`.
  int get recommendedImageCacheBytes {
    switch (tier) {
      case DevicePerformanceTier.low:
        return 24 << 20; // 24 MB
      case DevicePerformanceTier.medium:
        return 40 << 20; // 40 MB
      case DevicePerformanceTier.high:
        return 64 << 20; // 64 MB
    }
  }

  /// Cantidad máxima de imágenes decodificadas en RAM.
  int get recommendedImageCacheCount {
    switch (tier) {
      case DevicePerformanceTier.low:
        return 50;
      case DevicePerformanceTier.medium:
        return 80;
      case DevicePerformanceTier.high:
        return 120;
    }
  }

  /// Tope recomendado de blur gaussiano (`sigma`) para mantener 60–120 FPS.
  double get recommendedMaxBlurSigma {
    switch (tier) {
      case DevicePerformanceTier.low:
        return 4.5;
      case DevicePerformanceTier.medium:
        return 5.5;
      case DevicePerformanceTier.high:
        return 7.0;
    }
  }

  /// Indica si conviene desactivar animaciones decorativas infinitas (shimmer/pulsos).
  bool get shouldReduceAnimations => tier == DevicePerformanceTier.low;

  /// Aplica los límites recomendados al caché global de imágenes decodificadas.
  void applyImageCacheLimits() {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSizeBytes = recommendedImageCacheBytes;
    cache.maximumSize = recommendedImageCacheCount;
  }

  /// Etiqueta legible de RAM aproximada (ej. "4 GB RAM"), o vacío si no se conoce.
  String get ramLabel {
    if (totalRamMb <= 0) return '';
    final gb = (totalRamMb / 1024).round().clamp(1, 64);
    return '$gb GB RAM';
  }
}

class DevicePerformanceService {
  DevicePerformanceService._();

  static const MethodChannel _channel = MethodChannel(
    'com.casauniversitariadelagua/device_performance',
  );

  static DevicePerformanceInfo? _cached;

  /// Resultado ya resuelto (precargado en `main()`), o `null` si aún no se consultó.
  static DevicePerformanceInfo? get cachedInfo => _cached;

  /// Umbral de RAM (MB) por debajo del cual se considera un dispositivo limitado.
  /// En Android, equipos con ≤ 4 GB de RAM (~4096 MB) se benefician enormemente
  /// de usar Material 3 sin pases de BackdropFilter ni shaders.
  static const int lowEndRamThresholdMb = 4200;

  /// Umbral de RAM (MB) para clasificar gama media (~5–6 GB de RAM).
  static const int mediumRamThresholdMb = 6400;

  /// Clasifica el dispositivo en un nivel de rendimiento ([low], [medium], [high]).
  static DevicePerformanceTier classifyTier({
    required int totalRamMb,
    required bool isLowRamDevice,
    required int cpuCores,
    required int sdkInt,
  }) {
    if (classifyIsLowEnd(
      totalRamMb: totalRamMb,
      isLowRamDevice: isLowRamDevice,
      cpuCores: cpuCores,
      sdkInt: sdkInt,
    )) {
      return DevicePerformanceTier.low;
    }

    if ((totalRamMb > 0 && totalRamMb <= mediumRamThresholdMb) ||
        (cpuCores > 0 && cpuCores <= 6) ||
        (sdkInt > 0 && sdkInt <= 31)) {
      return DevicePerformanceTier.medium;
    }

    return DevicePerformanceTier.high;
  }

  /// Clasifica si el dispositivo tiene prestaciones limitadas con base en RAM,
  /// flag oficial de Android Go (`isLowRamDevice`), núcleos CPU y versión de SDK.
  static bool classifyIsLowEnd({
    required int totalRamMb,
    required bool isLowRamDevice,
    required int cpuCores,
    required int sdkInt,
  }) {
    if (isLowRamDevice) return true;
    if (totalRamMb > 0 && totalRamMb <= lowEndRamThresholdMb) return true;
    if (cpuCores > 0 && cpuCores <= 4) return true;
    if (sdkInt > 0 && sdkInt <= 29) return true;
    return false;
  }

  /// Consulta una única vez las prestaciones nativas del dispositivo y guarda el resultado en caché.
  static Future<DevicePerformanceInfo> getDevicePerformance() async {
    if (_cached != null) return _cached!;

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _cached = DevicePerformanceInfo.standard;
      return _cached!;
    }

    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getDevicePerformance',
      );
      if (raw == null) {
        _cached = DevicePerformanceInfo.standard;
        return _cached!;
      }

      final totalRamMb = (raw['totalRamMb'] as num?)?.toInt() ?? 0;
      final isLowRamDevice = raw['isLowRamDevice'] as bool? ?? false;
      final cpuCores = (raw['cpuCores'] as num?)?.toInt() ?? 0;
      final sdkInt = (raw['sdkInt'] as num?)?.toInt() ?? 0;

      final tier = classifyTier(
        totalRamMb: totalRamMb,
        isLowRamDevice: isLowRamDevice,
        cpuCores: cpuCores,
        sdkInt: sdkInt,
      );

      _cached = DevicePerformanceInfo(
        totalRamMb: totalRamMb,
        isLowRamDevice: isLowRamDevice,
        cpuCores: cpuCores,
        sdkInt: sdkInt,
        isLowEndDevice: tier == DevicePerformanceTier.low,
        tier: tier,
      );
      return _cached!;
    } catch (e) {
      debugPrint('DevicePerformanceService: No se pudo consultar hardware: $e');
      _cached = DevicePerformanceInfo.standard;
      return _cached!;
    }
  }
}
