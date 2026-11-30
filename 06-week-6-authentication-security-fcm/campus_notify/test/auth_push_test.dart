import 'dart:typed_data';
import 'package:campus_notify/data/api_client.dart';
import 'package:campus_notify/data/api_errors.dart';
import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/data/token_store.dart';
import 'package:campus_notify/messaging/push_service.dart';
import 'package:campus_notify/providers/auth_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTokenStore extends TokenStore {
  String? access;
  String? refresh;

  @override
  Future<void> save({required String access, required String refresh}) async {
    this.access = access;
    this.refresh = refresh;
  }

  @override
  Future<String?> readAccess() async => access;

  @override
  Future<String?> readRefresh() async => refresh;

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

class FakeAdapter implements HttpClientAdapter {
  int callCount = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    if (callCount == 1) {
      return ResponseBody.fromString('unauthorized', 401);
    }
    return ResponseBody.fromString('{"ok":true}', 200);
  }
}

void main() {
  test('routeFromMessage menangani route kosong dan tanpa slash', () {
    expect(routeFromMessage({}), '/');
    expect(routeFromMessage({'route': 'pengumuman/3'}), '/pengumuman/3');
    expect(routeFromMessage({'route': '/pengumuman/3'}), '/pengumuman/3');
  });

  test('data payload membawa id pengumuman', () {
    const data = {'route': '/pengumuman/3', 'id': '3'};
    expect(data['id'], '3');
    expect(routeFromMessage(data), '/pengumuman/3');
  });

  test('provider auth membaca status login dari token', () async {
    final store = FakeTokenStore()..access = 'mock-access';
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);

    expect(await container.read(authStateProvider.future), isTrue);

    await container.read(authStateProvider.notifier).logout();
    expect(store.access, isNull);
    expect(await container.read(authStateProvider.future), isFalse);
  });

  test('refresh gagal -> sesi dibersihkan (paksa login ulang)', () async {
    final store = FakeTokenStore()
      ..access = 'expired-access'
      ..refresh = '';
    var expiredCalled = false;

    final dio = buildApiClient(
      store,
      AuthRepository(),
      adapter: FakeAdapter(),
      onSessionExpired: () => expiredCalled = true,
    );

    await expectLater(
      dio.get('/protected'),
      throwsA(isA<DioException>()),
    );
    expect(store.access, isNull);
    expect(expiredCalled, isTrue);
  });

  test('Dio interceptor otomatis refresh sekali saat 401 dan retry request',
      () async {
    final store = FakeTokenStore()
      ..access = 'old-access'
      ..refresh = 'valid-refresh';
    final adapter = FakeAdapter();

    final dio = buildApiClient(
      store,
      AuthRepository(),
      adapter: adapter,
    );

    final response = await dio.get('/protected');
    expect(response.statusCode, 200);
    expect(adapter.callCount, 2);
    expect(store.access, startsWith('mock-access-renewed-'));
  });

  test('friendlyApiError memetakan 401, timeout, dan connectionError', () {
    final err401 = DioException(
      requestOptions: RequestOptions(path: '/test'),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: 401,
      ),
    );
    final errTimeout = DioException(
      requestOptions: RequestOptions(path: '/test'),
      type: DioExceptionType.connectionTimeout,
    );
    final errOffline = DioException(
      requestOptions: RequestOptions(path: '/test'),
      type: DioExceptionType.connectionError,
    );

    expect(friendlyApiError(err401), contains('401'));
    expect(friendlyApiError(errTimeout), contains('timeout'));
    expect(friendlyApiError(errOffline), contains('offline'));
  });

  test('maskToken memotong token agar tidak terekspos penuh', () {
    expect(maskToken('mock-access-token-super-secret'), 'mock-access-...');
    expect(maskToken(null), '-');
  });
}
