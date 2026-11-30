import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'models/comment.dart';
import 'providers.dart';
import 'repositories/comment_repository.dart';

/// Provider untuk CommentRepository menggunakan instance Dio terpusat
final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) => CommentRepository(ref.watch(dioProvider)),
);

/// AsyncNotifier untuk mengelola daftar komentar dengan penanganan error otomatis
class CommentListNotifier extends AsyncNotifier<List<Comment>> {
  @override
  Future<List<Comment>> build() async {
    // State awal adalah daftar kosong sebelum pemanggilan spesifik postId
    return const [];
  }

  /// Memuat komentar berdasarkan [postId]
  Future<void> fetchComments(int postId) async {
    state = const AsyncLoading();
    try {
      final repository = ref.read(commentRepositoryProvider);
      final comments = await repository.fetchComments(postId);
      state = AsyncData(comments);
    } catch (e, st) {
      // Error otomatis tersimpan sebagai AsyncError
      state = AsyncError(e, st);
    }
  }
}

/// AsyncNotifierProvider untuk komentar
final commentListProvider =
    AsyncNotifierProvider<CommentListNotifier, List<Comment>>(
  CommentListNotifier.new,
  retry: (retryCount, error) => null,
);

/// Provider pembantu berbasis Family untuk membaca komentar per post di layar detail
final postCommentsProvider =
    FutureProvider.family<List<Comment>, int>((ref, postId) async {
  final repository = ref.watch(commentRepositoryProvider);
  return repository.fetchComments(postId);
});
