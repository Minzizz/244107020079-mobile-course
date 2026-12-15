import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_notes/core/failures.dart';
import 'package:week7_clean_notes/features/notes/domain/entities/note.dart';
import 'package:week7_clean_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week7_clean_notes/features/settings/domain/entities/app_settings.dart';
import 'package:week7_clean_notes/features/settings/domain/repositories/settings_repository.dart';
import 'package:week7_clean_notes/features/settings/presentation/providers/settings_providers.dart';
import 'package:week7_clean_notes/main.dart';

import 'get_notes_test.dart';

class FakeSettingsRepository implements SettingsRepository {
  bool _dark = false;

  @override
  Future<({AppSettings settings, Failure? failure})> loadSettings() async {
    return (
      settings: AppSettings(darkMode: _dark, lastOpenedAt: null),
      failure: null,
    );
  }

  @override
  Future<Failure?> markOpenedNow() async => null;

  @override
  Future<Failure?> setDarkMode(bool value) async {
    _dark = value;
    return null;
  }
}

void main() {
  testWidgets('MyApp menampilkan daftar catatan dari repository palsu', (
    WidgetTester tester,
  ) async {
    final fakeNotes = FakeNoteRepository(
      items: [
        Note(
          id: 1,
          title: 'Clean Architecture',
          body: 'Domain bebas Flutter',
          updatedAt: DateTime(2026, 9, 27, 10, 0),
          dirty: true,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(fakeNotes),
          settingsRepositoryProvider.overrideWithValue(
            FakeSettingsRepository(),
          ),
        ],
        child: const MyApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Offline Notes'), findsOneWidget);
    expect(find.text('Clean Architecture'), findsOneWidget);
    expect(find.text('belum tersinkron'), findsOneWidget);
  });
}
