import '../../../../core/failures.dart';
import '../repositories/note_repository.dart';

class SyncNotes {
  const SyncNotes(this._repository);

  final NoteRepository _repository;

  Future<({int syncedCount, Failure? failure})> call({
    bool forceOffline = false,
  }) async {
    if (forceOffline) {
      return (
        syncedCount: 0,
        failure: const NetworkFailure(
          'Mode offline aktif. Matikan simulasi offline untuk sync.',
        ),
      );
    }

    final countResult = await _repository.countDirty();
    if (countResult.failure != null) {
      return (syncedCount: 0, failure: countResult.failure);
    }
    if (countResult.count == 0) {
      return (syncedCount: 0, failure: null);
    }

    // Simulasi upload catatan dirty ke server (last-write-wins berdasarkan updatedAt)
    await Future.delayed(const Duration(seconds: 1));
    final markFailure = await _repository.markAllSynced();
    if (markFailure != null) {
      return (syncedCount: 0, failure: markFailure);
    }

    return (syncedCount: countResult.count, failure: null);
  }
}
