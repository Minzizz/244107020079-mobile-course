import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_notes/features/settings/presentation/pages/settings_page.dart';
import 'package:week7_clean_notes/features/settings/presentation/providers/settings_providers.dart';
import 'package:week7_clean_notes/infrastructure/telemetry.dart';

import 'widget_test.dart';

class FakeTelemetryService implements TelemetryService {
  final List<({String name, Map<String, Object> parameters})> events = [];
  final List<({Object error, String? reason})> nonFatalErrors = [];

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object> parameters = const {},
  }) async {
    events.add((
      name: name,
      parameters: sanitizeTelemetryParameters(parameters),
    ));
  }

  @override
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    nonFatalErrors.add((error: error, reason: reason));
  }
}

void main() {
  group('Telemetry privacy & beta actions', () {
    test(
      'sanitizeTelemetryParameters membuang email, token, nik, dan secret',
      () {
        final sanitized = sanitizeTelemetryParameters({
          'screen_name': 'settings',
          'note_count': 4,
          'user_email': 'aziz@polinema.ac.id',
          'access_token': 'secret-jwt-123',
          'nik': '3573012345678901',
          'phone_number': '08123456789',
        });

        expect(sanitized.keys, containsAll(['screen_name', 'note_count']));
        expect(sanitized.containsKey('user_email'), isFalse);
        expect(sanitized.containsKey('access_token'), isFalse);
        expect(sanitized.containsKey('nik'), isFalse);
        expect(sanitized.containsKey('phone_number'), isFalse);
      },
    );

    testWidgets(
      'SettingsPage mencatat event Analytics non-sensitif dan error non-fatal',
      (tester) async {
        final fakeTelemetry = FakeTelemetryService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsRepositoryProvider.overrideWithValue(
                FakeSettingsRepository(),
              ),
              telemetryServiceProvider.overrideWithValue(fakeTelemetry),
            ],
            child: const MaterialApp(home: SettingsPage()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('beta-feedback-tile')));
        await tester.pumpAndSettle();

        expect(fakeTelemetry.events, hasLength(1));
        expect(fakeTelemetry.events.first.name, 'beta_feedback_sent');
        expect(fakeTelemetry.events.first.parameters, {
          'screen_name': 'settings',
        });

        await tester.tap(find.byKey(const Key('test-nonfatal-tile')));
        await tester.pumpAndSettle();

        expect(fakeTelemetry.nonFatalErrors, hasLength(1));
        expect(
          fakeTelemetry.nonFatalErrors.first.reason,
          'beta_telemetry_check',
        );
      },
    );
  });
}
