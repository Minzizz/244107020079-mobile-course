import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class TelemetryService {
  Future<void> logEvent({
    required String name,
    Map<String, Object> parameters = const {},
  });

  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  });
}

/// Menyaring parameter sensitif agar tidak pernah terkirim ke Analytics/Crashlytics.
Map<String, Object> sanitizeTelemetryParameters(
  Map<String, Object> rawParameters,
) {
  const blockedKeys = {
    'email',
    'token',
    'password',
    'nik',
    'phone',
    'secret',
    'api_key',
  };
  final cleaned = <String, Object>{};
  for (final entry in rawParameters.entries) {
    final keyLower = entry.key.toLowerCase();
    final isBlocked = blockedKeys.any(keyLower.contains);
    if (!isBlocked) {
      cleaned[entry.key] = entry.value;
    }
  }
  return cleaned;
}

class NoopTelemetryService implements TelemetryService {
  const NoopTelemetryService();

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object> parameters = const {},
  }) async {}

  @override
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {}
}

class FirebaseTelemetryService implements TelemetryService {
  FirebaseTelemetryService({
    FirebaseAnalytics? analytics,
    FirebaseCrashlytics? crashlytics,
  }) : _analytics = analytics ?? FirebaseAnalytics.instance,
       _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object> parameters = const {},
  }) async {
    final safeParams = sanitizeTelemetryParameters(parameters);
    await _analytics.logEvent(name: name, parameters: safeParams);
  }

  @override
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    await _crashlytics.recordError(error, stack, fatal: false, reason: reason);
  }
}

Future<TelemetryService> initializeTelemetry() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    return FirebaseTelemetryService();
  } catch (e) {
    if (kDebugMode) {
      debugPrint(
        'Firebase belum dikonfigurasi (menggunakan NoopTelemetryService): $e',
      );
    }
    return const NoopTelemetryService();
  }
}

final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  return const NoopTelemetryService();
});
