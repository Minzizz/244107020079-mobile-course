import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_notes/core/failures.dart';
import 'package:week7_clean_notes/core/format.dart';
import 'package:week7_clean_notes/features/notes/data/models/note_model.dart';
import 'package:week7_clean_notes/features/notes/domain/entities/note.dart';
import 'package:week7_clean_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week7_clean_notes/features/notes/domain/usecases/add_note.dart';
import 'package:week7_clean_notes/features/notes/domain/usecases/get_notes.dart';
import 'package:week7_clean_notes/features/notes/domain/usecases/sync_notes.dart';

class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository({List<Note> items = const [], this.fail = false})
    : items = List<Note>.from(items);

  final List<Note> items;
  final bool fail;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (fail) {
      return (
        notes: const <Note>[],
        failure: const LocalFailure('db locked (simulasi)'),
      );
    }
    return (notes: items, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> getNoteById(int id) async {
    for (final item in items) {
      if (item.id == id) return (note: item, failure: null);
    }
    return (note: null, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    final added = Note(
      id: items.length + 1,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 9, 27),
      dirty: true,
    );
    items.add(added);
    return (note: added, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> updateNote(Note note) async {
    return (note: note, failure: null);
  }

  @override
  Future<Failure?> deleteNote(int id) async => null;

  @override
  Future<({int count, Failure? failure})> countDirty() async {
    return (count: items.where((n) => n.dirty).length, failure: null);
  }

  @override
  Future<Failure?> markAllSynced() async {
    for (var i = 0; i < items.length; i++) {
      if (items[i].dirty) {
        items[i] = items[i].copyWith(dirty: false);
      }
    }
    return null;
  }
}

void main() {
  test('GetNotes meneruskan daftar dari repository', () async {
    final repo = FakeNoteRepository(
      items: [Note(title: 'A', updatedAt: DateTime(2026, 9, 27))],
    );
    final result = await GetNotes(repo).call();
    expect(result.failure, isNull);
    expect(result.notes.length, 1);
    expect(result.notes.first.title, 'A');
  });

  test('GetNotes meneruskan failure tanpa melempar', () async {
    final repo = FakeNoteRepository(fail: true);
    final result = await GetNotes(repo).call();
    expect(result.failure, isA<LocalFailure>());
    expect(result.notes, isEmpty);
  });

  test('AddNote menolak judul kosong dan menyimpan catatan valid', () async {
    final repo = FakeNoteRepository();
    final emptyResult = await AddNote(repo).call(title: '   ');
    expect(emptyResult.failure, isA<LocalFailure>());
    expect(emptyResult.note, isNull);

    final okResult = await AddNote(repo).call(title: 'Belajar Clean');
    expect(okResult.failure, isNull);
    expect(okResult.note?.title, 'Belajar Clean');
    expect(okResult.note?.dirty, isTrue);
  });

  test(
    'SyncNotes menolak saat offline dan membersihkan dirty saat online',
    () async {
      final repo = FakeNoteRepository(
        items: [
          Note(
            id: 1,
            title: 'Draft',
            updatedAt: DateTime(2026, 9, 27),
            dirty: true,
          ),
        ],
      );

      final offlineRes = await SyncNotes(repo).call(forceOffline: true);
      expect(offlineRes.failure, isA<NetworkFailure>());
      expect((await repo.countDirty()).count, 1);

      final onlineRes = await SyncNotes(repo).call(forceOffline: false);
      expect(onlineRes.failure, isNull);
      expect(onlineRes.syncedCount, 1);
      expect((await repo.countDirty()).count, 0);
    },
  );

  test('NoteModel fromMap aman terhadap field hilang dan toEntity bekerja', () {
    final model = NoteModel.fromMap({'title': 'Belanja'});
    final entity = model.toEntity();
    expect(entity.title, 'Belanja');
    expect(entity.body, '');
    expect(entity.dirty, isFalse);
  });

  test('core/format.dart memformat timestamp, route, dan pesan error', () {
    expect(sanitizeRoute(null), '/');
    expect(sanitizeRoute('note/3'), '/note/3');
    expect(cleanErrorMessage(Exception('Gagal muat')), 'Gagal muat');
    expect(formatTimestamp(DateTime(2026, 9, 27, 8, 5)), '27/09/2026 08:05');
  });
}
