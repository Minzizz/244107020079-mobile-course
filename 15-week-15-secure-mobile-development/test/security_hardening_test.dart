import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_notes/core/app_config.dart';
import 'package:week7_clean_notes/core/format.dart';
import 'package:week7_clean_notes/infrastructure/http_client.dart';
import 'package:week7_clean_notes/infrastructure/secure_token_store.dart';

class FakeTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  Future<void> save(String access, String refresh) async {
    if (access.trim().isEmpty || refresh.trim().isEmpty) {
      throw ArgumentError('Token tidak boleh kosong.');
    }
    _access = access.trim();
    _refresh = refresh.trim();
  }

  @override
  Future<String?> readAccess() async => _access;

  @override
  Future<String?> readRefresh() async => _refresh;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}

void main() {
  group('Security Hardening & Negative Tests', () {
    test('logout menghapus access dan refresh token dari TokenStore', () async {
      final store = FakeTokenStore();
      await store.save('access-demo', 'refresh-demo');
      expect(await store.readAccess(), 'access-demo');
      expect(await store.readRefresh(), 'refresh-demo');

      await store.clear();
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
    });

    test('TokenStore menolak token kosong (uji negatif)', () async {
      final store = FakeTokenStore();
      await expectLater(
        () => store.save('   ', 'refresh'),
        throwsArgumentError,
      );
    });

    test('AppConfig.validateHttpsBaseUrl menolak HTTP cleartext', () {
      expect(
        () => AppConfig.validateHttpsBaseUrl('http://staging.example.ac.id'),
        throwsArgumentError,
      );
      final valid = AppConfig.validateHttpsBaseUrl('https://api.example.ac.id');
      expect(valid.scheme, 'https');
      expect(valid.host, 'api.example.ac.id');
    });

    test('cleanErrorMessage menyamarkan Bearer token, API key, dan email', () {
      final msg = cleanErrorMessage(
        Exception(
          'Auth gagal Bearer eyJhbGciOiJIUzI1NiJ9.abc user aziz@polinema.ac.id key AIzaSy1234567890abcd',
        ),
      );

      expect(msg, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(msg, isNot(contains('aziz@polinema.ac.id')));
      expect(msg, isNot(contains('AIzaSy1234567890abcd')));
      expect(msg, contains('Bearer [TOKEN_DISAMARKAN]'));
      expect(msg, contains('[EMAIL_DISAMARKAN]'));
      expect(msg, contains('[KEY_DISAMARKAN]'));
    });

    test('buildPinnedDio menolak sertifikat kosong (uji negatif)', () {
      expect(() => buildPinnedDio(const <int>[]), throwsArgumentError);
    });
  });
}
