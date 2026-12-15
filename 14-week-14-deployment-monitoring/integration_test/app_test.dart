import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:week7_clean_notes/core/failures.dart';
import 'package:week7_clean_notes/features/notes/domain/entities/note.dart';
import 'package:week7_clean_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week7_clean_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week7_clean_notes/features/settings/domain/entities/app_settings.dart';
import 'package:week7_clean_notes/features/settings/domain/repositories/settings_repository.dart';
import 'package:week7_clean_notes/features/settings/presentation/providers/settings_providers.dart';
import 'package:week7_clean_notes/main.dart';

class _InMemoryNoteRepository implements NoteRepository {
  final List<Note> _items = [];

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    return (notes: List<Note>.from(_items), failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> getNoteById(int id) async {
    for (final item in _items) {
      if (item.id == id) return (note: item, failure: null);
    }
    return (note: null, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    final note = Note(
      id: _items.length + 1,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 11, 9),
      dirty: true,
    );
    _items.add(note);
    return (note: note, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> updateNote(Note note) async =>
      (note: note, failure: null);

  @override
  Future<Failure?> deleteNote(int id) async {
    _items.removeWhere((n) => n.id == id);
    return null;
  }

  @override
  Future<({int count, Failure? failure})> countDirty() async {
    return (count: _items.where((n) => n.dirty).length, failure: null);
  }

  @override
  Future<Failure?> markAllSynced() async => null;
}

class _InMemorySettingsRepository implements SettingsRepository {
  bool _dark = false;

  @override
  Future<({AppSettings settings, Failure? failure})> loadSettings() async {
    return (settings: AppSettings(darkMode: _dark), failure: null);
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
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pengguna dapat menambah dan mencari catatan end-to-end', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(_InMemoryNoteRepository()),
          settingsRepositoryProvider.overrideWithValue(
            _InMemorySettingsRepository(),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Tambah catatan baru
    await tester.tap(find.byKey(const Key('add-note-fab')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('note-title-field')),
      'Catatan Integrasi',
    );
    await tester.tap(find.byKey(const Key('note-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Catatan Integrasi'), findsOneWidget);

    // 2. Uji pencarian yang tidak cocok -> empty state -> reset
    await tester.enterText(
      find.byKey(const Key('notes-search-field')),
      'tidak-ada',
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Tidak ada catatan yang cocok dengan "tidak-ada".'),
      findsOneWidget,
    );

    await tester.tap(find.text('Reset Pencarian'));
    await tester.pumpAndSettle();

    expect(find.text('Catatan Integrasi'), findsOneWidget);
  });
}
