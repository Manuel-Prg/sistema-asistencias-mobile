import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Información del paquete instalada (leída automáticamente desde `pubspec.yaml`
/// / `AndroidManifest` en tiempo de ejecución).
final appPackageInfoProvider = FutureProvider<PackageInfo>((ref) {
  return PackageInfo.fromPlatform();
});
