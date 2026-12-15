import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../core/app_config.dart';

class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this.dio,
    this.maxRetries = 2,
    this.retryDelay = const Duration(milliseconds: 400),
  });

  final Dio dio;
  final int maxRetries;
  final Duration retryDelay;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra['retry_attempt'] as int?) ?? 0;
    final isTransient =
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;

    if (!isTransient || attempt >= maxRetries) {
      handler.next(err);
      return;
    }

    await Future<void>.delayed(retryDelay * (attempt + 1));
    err.requestOptions.extra['retry_attempt'] = attempt + 1;

    try {
      final response = await dio.fetch<dynamic>(err.requestOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}

Dio buildPinnedDio(
  List<int> pinnedCaBytes, {
  String baseUrl = AppConfig.apiBaseUrl,
}) {
  final validated = AppConfig.validateHttpsBaseUrl(baseUrl);
  if (pinnedCaBytes.isEmpty) {
    throw ArgumentError.value(
      pinnedCaBytes,
      'pinnedCaBytes',
      'Sertifikat CA untuk pinning tidak boleh kosong.',
    );
  }

  final context = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(pinnedCaBytes);

  final dio = Dio(
    BaseOptions(
      baseUrl: validated.toString(),
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      headers: const {'Accept': 'application/json', 'Accept-Encoding': 'gzip'},
    ),
  );

  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient(context: context);
      client.badCertificateCallback = (_, _, _) => false;
      return client;
    },
  );
  dio.interceptors.add(RetryInterceptor(dio: dio));
  return dio;
}

Dio createJsonPlaceholderDio() {
  final validated = AppConfig.validateHttpsBaseUrl(AppConfig.apiBaseUrl);
  final dio = Dio(
    BaseOptions(
      baseUrl: validated.toString(),
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      headers: const {'Accept': 'application/json', 'Accept-Encoding': 'gzip'},
    ),
  );
  dio.interceptors.add(RetryInterceptor(dio: dio));
  return dio;
}
