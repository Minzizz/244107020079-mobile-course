import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_notes/core/failures.dart';
import 'package:week7_clean_notes/features/notes/domain/entities/note.dart';
import 'package:week7_clean_notes/features/notes/presentation/widgets/note_tile.dart';
import 'package:week7_clean_notes/features/posts/domain/entities/post.dart';
import 'package:week7_clean_notes/features/posts/domain/repositories/post_repository.dart';
import 'package:week7_clean_notes/features/posts/presentation/pages/posts_page.dart';
import 'package:week7_clean_notes/features/posts/presentation/providers/posts_providers.dart';

class FakePaginatedPostRepository implements PostRepository {
  FakePaginatedPostRepository({
    this.cached = const [],
    this.pages = const {},
    this.failRemote = false,
  });

  final List<Post> cached;
  final Map<int, List<Post>> pages;
  final bool failRemote;
  int remoteCalls = 0;

  @override
  Future<({List<Post> posts, Failure? failure})> readCachedPosts() async {
    return (posts: cached, failure: null);
  }

  @override
  Future<({List<Post> posts, Failure? failure})> refreshRemotePosts({
    int page = 1,
    int limit = 15,
  }) async {
    remoteCalls++;
    if (failRemote) {
      return (
        posts: const <Post>[],
        failure: const NetworkFailure('Server offline (simulasi)'),
      );
    }
    return (posts: pages[page] ?? const <Post>[], failure: null);
  }
}

void main() {
  test(
    'CachedPostsNotifier memuat cache lalu pagination halaman berikutnya',
    () async {
      final page1 = List<Post>.generate(
        15,
        (i) => Post(
          id: i + 1,
          userId: 1,
          title: 'Post ${i + 1}',
          body: 'Body ${i + 1}',
        ),
      );
      final page2 = <Post>[
        const Post(id: 16, userId: 1, title: 'Post 16', body: 'Body 16'),
      ];
      final repo = FakePaginatedPostRepository(
        cached: const [Post(id: 99, userId: 1, title: 'Cached', body: 'Lokal')],
        pages: {1: page1, 2: page2},
      );

      final container = ProviderContainer(
        overrides: [postRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final initial = await container.read(cachedPostsProvider.future);
      expect(initial.posts.length, 1);
      expect(initial.posts.first.title, 'Cached');

      // Tunggu revalidasi latar belakang (Stale-While-Revalidate) selesai
      await Future<void>.delayed(Duration.zero);
      final revalidated = container.read(cachedPostsProvider).value!;
      expect(revalidated.posts.length, 15);
      expect(revalidated.hasMore, isTrue);

      await container.read(cachedPostsProvider.notifier).loadNextPage();
      final updated = container.read(cachedPostsProvider).value!;
      expect(updated.posts.length, 16);
      expect(updated.page, 2);
      expect(updated.hasMore, isFalse);
    },
  );

  testWidgets('NoteTile dibungkus RepaintBoundary untuk isolasi paint', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteTile(
            note: Note(
              id: 1,
              title: 'Optimasi',
              updatedAt: DateTime(2026, 10, 26),
              dirty: true,
            ),
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(NoteTile),
        matching: find.byType(RepaintBoundary),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'PostsPage menampilkan data cache saat remote gagal (SWR fallback)',
    (tester) async {
      final repo = FakePaginatedPostRepository(
        cached: const [
          Post(id: 1, userId: 1, title: 'Judul Cache', body: 'Isi Cache'),
        ],
        failRemote: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [postRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: PostsPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Judul Cache'), findsOneWidget);
    },
  );
}
