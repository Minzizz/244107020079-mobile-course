import '../../../../core/failures.dart';
import '../entities/post.dart';
import '../repositories/post_repository.dart';

class GetCachedPosts {
  const GetCachedPosts(this._repository);

  final PostRepository _repository;

  Future<({List<Post> posts, Failure? failure})> readCache() {
    return _repository.readCachedPosts();
  }

  Future<({List<Post> posts, Failure? failure})> refreshRemote({
    bool forceOffline = false,
    int page = 1,
    int limit = 15,
  }) async {
    if (forceOffline) {
      return (
        posts: const <Post>[],
        failure: const NetworkFailure(
          'Mode offline aktif. Menampilkan data cache lokal.',
        ),
      );
    }
    return _repository.refreshRemotePosts(page: page, limit: limit);
  }
}
