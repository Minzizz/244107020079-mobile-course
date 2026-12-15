import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/failures.dart';
import '../../domain/entities/post.dart';
import '../../domain/repositories/post_repository.dart';
import '../models/post_model.dart';

class PostRepositoryImpl implements PostRepository {
  PostRepositoryImpl({required this._openDb, required this._dio});

  final Future<Database> Function() _openDb;
  final Dio _dio;

  @override
  Future<({List<Post> posts, Failure? failure})> readCachedPosts() async {
    try {
      final db = await _openDb();
      final rows = await db.query('cached_posts', orderBy: 'id ASC');
      final posts = rows
          .map((row) {
            final raw = row['payload'] as String? ?? '{}';
            final decoded = jsonDecode(raw);
            if (decoded is Map<String, dynamic>) {
              return PostModel.fromJson(decoded).toEntity();
            }
            return null;
          })
          .whereType<Post>()
          .toList();
      return (posts: posts, failure: null);
    } catch (e) {
      return (
        posts: const <Post>[],
        failure: LocalFailure('Gagal membaca cache posts: $e'),
      );
    }
  }

  @override
  Future<({List<Post> posts, Failure? failure})> refreshRemotePosts({
    int page = 1,
    int limit = 15,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/posts',
        queryParameters: {'_page': page, '_limit': limit},
      );
      final data = response.data ?? [];
      final models = data
          .whereType<Map<String, dynamic>>()
          .map(PostModel.fromJson)
          .toList();

      final db = await _openDb();
      final now = DateTime.now().toIso8601String();
      await db.transaction((txn) async {
        if (page == 1) {
          await txn.delete('cached_posts');
        }
        for (final post in models) {
          await txn.insert('cached_posts', {
            'id': post.id,
            'payload': jsonEncode(post.toJson()),
            'cached_at': now,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });

      return (posts: models.map((m) => m.toEntity()).toList(), failure: null);
    } on DioException catch (e) {
      return (
        posts: const <Post>[],
        failure: NetworkFailure(
          'Gagal mengambil data server (${e.type.name}).',
        ),
      );
    } catch (e) {
      return (
        posts: const <Post>[],
        failure: NetworkFailure('Gagal memperbarui posts: $e'),
      );
    }
  }
}
