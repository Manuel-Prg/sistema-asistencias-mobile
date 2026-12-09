import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_asistencia_mobile/services/device_performance_service.dart';

void main() {
  group('DevicePerformanceService.classifyIsLowEnd', () {
    test('detecta dispositivos Android Go (isLowRamDevice = true)', () {
      expect(
        DevicePerformanceService.classifyIsLowEnd(
          totalRamMb: 6144,
          isLowRamDevice: true,
          cpuCores: 8,
          sdkInt: 34,
        ),
        isTrue,
      );
    });

    test('detecta equipos con <= 4 GB de RAM como limitados', () {
      expect(
        DevicePerformanceService.classifyIsLowEnd(
          totalRamMb: 3800,
          isLowRamDevice: false,
          cpuCores: 8,
          sdkInt: 33,
        ),
        isTrue,
      );
    });

    test('detecta equipos con <= 4 núcleos o Android <= 10 como limitados', () {
      expect(
        DevicePerformanceService.classifyIsLowEnd(
          totalRamMb: 6144,
          isLowRamDevice: false,
          cpuCores: 4,
          sdkInt: 33,
        ),
        isTrue,
      );

      expect(
        DevicePerformanceService.classifyIsLowEnd(
          totalRamMb: 6144,
          isLowRamDevice: false,
          cpuCores: 8,
          sdkInt: 29,
        ),
        isTrue,
      );
    });

    test('clasifica equipos modernos (6+ GB RAM, 8 núcleos, Android 11+) como estándar', () {
      expect(
        DevicePerformanceService.classifyIsLowEnd(
          totalRamMb: 8192,
          isLowRamDevice: false,
          cpuCores: 8,
          sdkInt: 35,
        ),
        isFalse,
      );
    });
  });

  group('DevicePerformanceService.classifyTier', () {
    test('clasifica gama baja (low) y aplica límites estrictos', () {
      final tier = DevicePerformanceService.classifyTier(
        totalRamMb: 4096,
        isLowRamDevice: false,
        cpuCores: 8,
        sdkInt: 33,
      );
      expect(tier, DevicePerformanceTier.low);

      const info = DevicePerformanceInfo(
        totalRamMb: 4096,
        isLowRamDevice: false,
        cpuCores: 8,
        sdkInt: 33,
        isLowEndDevice: true,
        tier: DevicePerformanceTier.low,
      );
      expect(info.shouldReduceAnimations, isTrue);
      expect(info.recommendedImageCacheBytes, 24 << 20);
      expect(info.recommendedMaxBlurSigma, 4.5);
    });

    test('clasifica gama media (medium) para equipos de 6 GB RAM o Android 11-12', () {
      expect(
        DevicePerformanceService.classifyTier(
          totalRamMb: 6144,
          isLowRamDevice: false,
          cpuCores: 8,
          sdkInt: 34,
        ),
        DevicePerformanceTier.medium,
      );
      expect(
        DevicePerformanceService.classifyTier(
          totalRamMb: 8192,
          isLowRamDevice: false,
          cpuCores: 8,
          sdkInt: 31,
        ),
        DevicePerformanceTier.medium,
      );
    });

    test('clasifica gama alta (high) para equipos de 8+ GB RAM, 8 núcleos y Android 13+', () {
      expect(
        DevicePerformanceService.classifyTier(
          totalRamMb: 8192,
          isLowRamDevice: false,
          cpuCores: 8,
          sdkInt: 34,
        ),
        DevicePerformanceTier.high,
      );
    });
  });
}
