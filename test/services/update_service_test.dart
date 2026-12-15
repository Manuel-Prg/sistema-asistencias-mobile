import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_asistencia_mobile/models/app_version_info.dart';
import 'package:sistema_asistencia_mobile/services/update_service.dart';

void main() {
  group('UpdateService - Comparación de Versiones Semver', () {
    test('isVersionHigher detecta incrementos de patch, minor y major', () {
      expect(UpdateService.isVersionHigher('1.0.1', '1.0.0'), isTrue);
      expect(UpdateService.isVersionHigher('1.1.0', '1.0.5'), isTrue);
      expect(UpdateService.isVersionHigher('2.0.0', '1.9.9'), isTrue);
      expect(UpdateService.isVersionHigher('1.2.0', '1.1.9'), isTrue);
    });

    test('isVersionHigher rechaza versiones iguales o inferiores', () {
      expect(UpdateService.isVersionHigher('1.0.0', '1.0.0'), isFalse);
      expect(UpdateService.isVersionHigher('0.9.9', '1.0.0'), isFalse);
      expect(UpdateService.isVersionHigher('1.0.1', '1.0.2'), isFalse);
    });

    test('AppVersionInfo deserializa correctamente desde JSON de Supabase', () {
      final json = {
        'version': '1.1.0',
        'build_number': 2,
        'apk_url': 'https://ejemplo.com/app-release.apk',
        'changelog': '- Corrección de notificaciones\n- Nuevo dock animado',
        'is_mandatory': true,
        'created_at': '2026-11-11T12:00:00Z',
      };

      final info = AppVersionInfo.fromJson(json);

      expect(info.version, equals('1.1.0'));
      expect(info.buildNumber, equals(2));
      expect(info.apkUrl, equals('https://ejemplo.com/app-release.apk'));
      expect(info.changelog, contains('Nuevo dock animado'));
      expect(info.isMandatory, isTrue);
      expect(info.releaseDate, isNotNull);
    });

    test('isTrustedApkUrl solo acepta enlaces HTTPS .apk del host oficial', () {
      expect(
        UpdateService.isTrustedApkUrl(
          'https://xijynpbqfdavdueycric.supabase.co/storage/v1/object/public/releases/app-release.apk',
        ),
        isTrue,
      );
      expect(
        UpdateService.isTrustedApkUrl(
          'http://xijynpbqfdavdueycric.supabase.co/storage/v1/object/public/releases/app-release.apk',
        ),
        isFalse,
      );
      expect(
        UpdateService.isTrustedApkUrl('https://evil.example.com/app-release.apk'),
        isFalse,
      );
      expect(
        UpdateService.isTrustedApkUrl(
          'https://xijynpbqfdavdueycric.supabase.co/storage/v1/object/public/releases/notes.txt',
        ),
        isFalse,
      );
    });

    test('buildCacheBustedApkUrl agrega versión, build y sigue siendo URL confiable', () {
      final busted = UpdateService.buildCacheBustedApkUrl(
        'https://xijynpbqfdavdueycric.supabase.co/storage/v1/object/public/assets/releases/app-release.apk',
        version: '1.0.13',
        buildNumber: 14,
        timestampMs: 1700000000000,
      );

      expect(UpdateService.isTrustedApkUrl(busted), isTrue);
      expect(busted, contains('v=1.0.13'));
      expect(busted, contains('b=14'));
      expect(busted, contains('t=1700000000000'));
    });

    test('buildDestinationFilename incluye versión y build para evitar colisión en caché', () {
      expect(
        UpdateService.buildDestinationFilename(version: '1.0.13', buildNumber: 14),
        equals('sistema_asistencia_v1_0_13_b14.apk'),
      );
      expect(
        UpdateService.buildDestinationFilename(),
        equals('sistema_asistencia_update.apk'),
      );
    });
  });
}

