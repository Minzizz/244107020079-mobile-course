import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../infrastructure/database.dart';
import '../../data/repositories/note_repository_impl.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/usecases/add_note.dart';
import '../../domain/usecases/get_notes.dart';
import '../../domain/usecases/sync_notes.dart';

// Data layer DI
final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl(openDb: openNotesDb);
});

// Domain layer DI
final getNotesProvider = Provider<GetNotes>((ref) {
  return GetNotes(ref.watch(noteRepositoryProvider));
});

final addNoteProvider = Provider<AddNote>((ref) {
  return AddNote(ref.watch(noteRepositoryProvider));
});

final syncNotesProvider = Provider<SyncNotes>((ref) {
  return SyncNotes(ref.watch(noteRepositoryProvider));
});

// Presentation state
class NotesNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() async {
    final result = await ref.watch(getNotesProvider).call();
    if (result.failure != null) {
      throw Exception(result.failure!.message);
    }
    return result.notes;
  }

  Future<String?> addNote({required String title, String body = ''}) async {
    final result = await ref.read(addNoteProvider).call(
          title: title,
          body: body,
        );
    if (result.failure != null) {
      return result.failure!.message;
    }
    ref.invalidateSelf();
    return null;
  }

  Future<String?> updateNote(Note note) async {
    final result = await ref.read(noteRepositoryProvider).updateNote(note);
    if (result.failure != null) {
      return result.failure!.message;
    }
    ref.invalidateSelf();
    if (note.id != null) {
      ref.invalidate(noteDetailProvider(note.id!));
    }
    return null;
  }

  Future<String?> deleteNote(int id) async {
    final failure = await ref.read(noteRepositoryProvider).deleteNote(id);
    if (failure != null) {
      return failure.message;
    }
    ref.invalidateSelf();
    ref.invalidate(noteDetailProvider(id));
    return null;
  }
}

final notesProvider = AsyncNotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
  retry: (retryCount, error) => null,
);

final dirtyCountProvider = FutureProvider<int>(
  (ref) async {
    ref.watch(notesProvider);
    final result = await ref.watch(noteRepositoryProvider).countDirty();
    if (result.failure != null) {
      throw Exception(result.failure!.message);
    }
    return result.count;
  },
  retry: (retryCount, error) => null,
);

final noteDetailProvider = FutureProvider.family<Note?, int>(
  (ref, id) async {
    final result = await ref.watch(noteRepositoryProvider).getNoteById(id);
    if (result.failure != null) {
      throw Exception(result.failure!.message);
    }
    return result.note;
  },
  retry: (retryCount, error) => null,
);
