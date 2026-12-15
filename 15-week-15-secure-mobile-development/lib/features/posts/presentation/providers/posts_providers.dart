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

class PostsFeedState {
  const PostsFeedState({
    this.posts = const [],
    this.page = 1,
    this.hasMore = true,
    this.isLoadingMore = false,
  });

  final List<Post> posts;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  PostsFeedState copyWith({
    List<Post>? posts,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return PostsFeedState(
      posts: posts ?? this.posts,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class CachedPostsNotifier extends AsyncNotifier<PostsFeedState> {
  static const int pageSize = 15;
  bool _hasTriggeredBgRefresh = false;

  @override
  Future<PostsFeedState> build() async {
    final useCase = ref.watch(getCachedPostsProvider);
    final cachedResult = await useCase.readCache();
    if (cachedResult.failure != null) {
      throw Exception(cachedResult.failure!.message);
    }
    if (!_hasTriggeredBgRefresh) {
      _hasTriggeredBgRefresh = true;
      unawaited(refreshInBackground());
    }
    return PostsFeedState(posts: cachedResult.posts, page: 1, hasMore: true);
  }

  Future<void> refreshInBackground() async {
    final offline = ref.read(forceOfflineProvider);
    final result = await ref
        .read(getCachedPostsProvider)
        .refreshRemote(forceOffline: offline, page: 1, limit: pageSize);
    if (result.failure == null && ref.mounted) {
      state = AsyncData(
        PostsFeedState(
          posts: result.posts,
          page: 1,
          hasMore: result.posts.length >= pageSize,
        ),
      );
    }
  }

  Future<String?> manualRefresh() async {
    final offline = ref.read(forceOfflineProvider);
    final result = await ref
        .read(getCachedPostsProvider)
        .refreshRemote(forceOffline: offline, page: 1, limit: pageSize);
    if (result.failure != null) {
      return result.failure!.message;
    }
    if (ref.mounted) {
      state = AsyncData(
        PostsFeedState(
          posts: result.posts,
          page: 1,
          hasMore: result.posts.length >= pageSize,
        ),
      );
    }
    return null;
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    final offline = ref.read(forceOfflineProvider);
    if (offline) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    final nextPage = current.page + 1;
    final result = await ref
        .read(getCachedPostsProvider)
        .refreshRemote(forceOffline: false, page: nextPage, limit: pageSize);

    if (!ref.mounted) return;
    if (result.failure != null) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
      return;
    }

    final existingIds = current.posts.map((p) => p.id).toSet();
    final uniqueNew = result.posts
        .where((p) => !existingIds.contains(p.id))
        .toList();

    state = AsyncData(
      PostsFeedState(
        posts: [...current.posts, ...uniqueNew],
        page: nextPage,
        hasMore: result.posts.length >= pageSize,
        isLoadingMore: false,
      ),
    );
  }
}

final cachedPostsProvider =
    AsyncNotifierProvider<CachedPostsNotifier, PostsFeedState>(
      CachedPostsNotifier.new,
      retry: (retryCount, error) => null,
    );
