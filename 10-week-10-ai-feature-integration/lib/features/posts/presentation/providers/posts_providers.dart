import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../infrastructure/database.dart';
import '../../../../infrastructure/http_client.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/repositories/post_repository_impl.dart';
import '../../domain/entities/post.dart';
import '../../domain/repositories/post_repository.dart';
import '../../domain/usecases/get_cached_posts.dart';

final postRepositoryProvider = Provider<PostRepository>((ref) {
  return PostRepositoryImpl(
    openDb: openNotesDb,
    dio: createJsonPlaceholderDio(),
  );
});

final getCachedPostsProvider = Provider<GetCachedPosts>((ref) {
  return GetCachedPosts(ref.watch(postRepositoryProvider));
});

class CachedPostsNotifier extends AsyncNotifier<List<Post>> {
  bool _hasTriggeredBgRefresh = false;

  @override
  Future<List<Post>> build() async {
    final useCase = ref.watch(getCachedPostsProvider);
    final cachedResult = await useCase.readCache();
    if (cachedResult.failure != null) {
      throw Exception(cachedResult.failure!.message);
    }
    if (!_hasTriggeredBgRefresh) {
      _hasTriggeredBgRefresh = true;
      unawaited(refreshInBackground());
    }
    return cachedResult.posts;
  }

  Future<void> refreshInBackground() async {
    final offline = ref.read(forceOfflineProvider);
    final result = await ref
        .read(getCachedPostsProvider)
        .refreshRemote(forceOffline: offline);
    if (result.failure == null && ref.mounted) {
      state = AsyncData(result.posts);
    }
  }

  Future<String?> manualRefresh() async {
    final offline = ref.read(forceOfflineProvider);
    final result = await ref
        .read(getCachedPostsProvider)
        .refreshRemote(forceOffline: offline);
    if (result.failure != null) {
      return result.failure!.message;
    }
    if (ref.mounted) {
      state = AsyncData(result.posts);
    }
    return null;
  }
}

final cachedPostsProvider =
    AsyncNotifierProvider<CachedPostsNotifier, List<Post>>(
      CachedPostsNotifier.new,
      retry: (retryCount, error) => null,
    );
