import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:week5_offline_notes/data/local/note.dart';
import 'package:week5_offline_notes/data/prefs.dart';
import 'package:week5_offline_notes/data/providers.dart';
import 'package:week5_offline_notes/data/repositories/note_repository.dart';
import 'package:week5_offline_notes/data/sync.dart';

class FakeNoteRepository extends NoteRepository {
  FakeNoteRepository({List<Note> items = const [], this.throwError = false})
      : items = List<Note>.from(items),
        super(openDb: () => throw UnimplementedError());

  final List<Note> items;
  final bool throwError;

  @override
  Future<List<Note>> fetchNotes() async {
    if (throwError) throw Exception('db locked (simulasi)');
    return items;
  }

  @override
  Future<int> countDirty() =>
      Future.value(items.where((n) => n.dirty).length);

  @override
  Future<void> markAllSynced() async {
    for (var i = 0; i < items.length; i++) {
      if (items[i].dirty) {
        items[i] = items[i].copyWith(dirty: false);
      }
    }
  }
}

void main() {
  test('fromMap aman terhadap field yang hilang', () {
    final note = Note.fromMap({'title': 'Belanja'});
    expect(note.title, 'Belanja');
    expect(note.body, '');
    expect(note.dirty, isFalse);
  });

  test('flag dirty bertahan pada serialisasi', () {
    final note = Note(
      title: 'a',
      updatedAt: DateTime(2026, 9, 18),
      dirty: true,
    );
    final restored = Note.fromMap(note.toMap());
    expect(restored.dirty, isTrue);
  });

  test('provider sukses dengan repository palsu', () async {
    final container = ProviderContainer(
      overrides: [
        noteRepositoryProvider.overrideWithValue(
          FakeNoteRepository(items: [
            Note(title: 'Tes', updatedAt: DateTime.now()),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);
    final notes = await container.read(notesProvider.future);
    expect(notes.length, 1);
    expect(notes.first.title, 'Tes');
  });

  test('provider error dengan repository palsu', () async {
    final container = ProviderContainer(
      overrides: [
        noteRepositoryProvider.overrideWithValue(
          FakeNoteRepository(throwError: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    await expectLater(
      container.read(notesProvider.future),
      throwsA(isA<Exception>()),
    );
  });

  test('syncNotes membersihkan flag dirty saat online dan menolak saat offline',
      () async {
    final repo = FakeNoteRepository(items: [
      Note(id: 1, title: 'Offline 1', updatedAt: DateTime.now(), dirty: true),
      Note(id: 2, title: 'Synced', updatedAt: DateTime.now(), dirty: false),
    ]);

    await expectLater(
      syncNotes(repo, forceOffline: true),
      throwsA(isA<Exception>()),
    );
    expect(await repo.countDirty(), 1);

    final synced = await syncNotes(repo, forceOffline: false);
    expect(synced, 1);
    expect(await repo.countDirty(), 0);
  });

  test('PrefsRepository menyimpan dan membaca dark mode', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = PrefsRepository();
    expect(await prefs.getDarkMode(), isFalse);
    await prefs.setDarkMode(true);
    expect(await prefs.getDarkMode(), isTrue);
  });
}
