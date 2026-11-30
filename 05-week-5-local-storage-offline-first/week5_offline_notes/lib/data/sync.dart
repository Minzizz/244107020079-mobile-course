import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'local/db.dart';
import 'providers.dart';
import 'repositories/note_repository.dart';

class Post {
  const Post({
    required this.userId,
    required this.id,
    required this.title,
    required this.body,
  });

  final int userId;
  final int id;
  final String title;
  final String body;

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'id': id,
        'title': title,
        'body': body,
      };
}

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: 'https://jsonplaceholder.typicode.com',
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      headers: {'Accept': 'application/json'},
    ),
  );
});

Future<List<Post>> readCachedPosts({
  Future<Database> Function()? openDb,
}) async {
  final db = await (openDb ?? openNotesDb)();
  final rows = await db.query('cached_posts', orderBy: 'id ASC');
  return rows
      .map((row) {
        final raw = row['payload'] as String? ?? '{}';
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return Post.fromJson(decoded);
        }
        return null;
      })
      .whereType<Post>()
      .toList();
}

Future<void> saveCachedPosts(
  List<Post> posts, {
  Future<Database> Function()? openDb,
}) async {
  final db = await (openDb ?? openNotesDb)();
  final now = DateTime.now().toIso8601String();
  await db.transaction((txn) async {
    await txn.delete('cached_posts');
    for (final post in posts) {
      await txn.insert(
        'cached_posts',
        {
          'id': post.id,
          'payload': jsonEncode(post.toJson()),
          'cached_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  });
}

class CachedPostsNotifier extends AsyncNotifier<List<Post>> {
  bool _hasTriggeredBgRefresh = false;

  @override
  Future<List<Post>> build() async {
    return loadPostsCacheFirst();
  }

  Future<List<Post>> loadPostsCacheFirst() async {
    final cached = await readCachedPosts();
    if (!_hasTriggeredBgRefresh) {
      _hasTriggeredBgRefresh = true;
      unawaited(refreshPostsInBackground());
    }
    return cached;
  }

  Future<void> refreshPostsInBackground() async {
    if (ref.read(forceOfflineProvider)) return;
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.get<List<dynamic>>('/posts');
      final data = response.data ?? [];
      final posts = data
          .whereType<Map<String, dynamic>>()
          .map(Post.fromJson)
          .take(20)
          .toList();
      await saveCachedPosts(posts);
      if (ref.mounted) {
        state = AsyncData(posts);
      }
    } catch (_) {
      // Tetap gunakan cache lokal jika perangkat offline atau request gagal.
    }
  }

  Future<bool> manualRefresh() async {
    if (ref.read(forceOfflineProvider)) {
      return false;
    }
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.get<List<dynamic>>('/posts');
      final data = response.data ?? [];
      final posts = data
          .whereType<Map<String, dynamic>>()
          .map(Post.fromJson)
          .take(20)
          .toList();
      await saveCachedPosts(posts);
      if (ref.mounted) {
        state = AsyncData(posts);
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}

final cachedPostsProvider =
    AsyncNotifierProvider<CachedPostsNotifier, List<Post>>(
  CachedPostsNotifier.new,
  retry: (retryCount, error) => null,
);

/// Simulasi sinkronisasi catatan yang memiliki dirty = 1 ke server.
/// Aturan konflik: last-write-wins berdasarkan field updated_at.
Future<int> syncNotes(
  NoteRepository repo, {
  bool forceOffline = false,
}) async {
  if (forceOffline) {
    throw Exception('Mode offline aktif. Matikan simulasi offline untuk sync.');
  }
  final dirtyCount = await repo.countDirty();
  if (dirtyCount == 0) return 0;

  // Simulasi upload: pada project nyata, kirim tiap catatan dirty
  // ke REST API di sini, lalu tandai bersih bila server menjawab 2xx.
  await Future.delayed(const Duration(seconds: 1));
  await repo.markAllSynced();
  return dirtyCount;
}
