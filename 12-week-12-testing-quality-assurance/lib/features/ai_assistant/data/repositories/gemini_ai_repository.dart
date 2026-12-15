import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/failures.dart';
import '../../domain/repositories/ai_repository.dart';

class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _apiKeyStorageKey = 'ai_api_key';

  @override
  Future<String?> readApiKey() => _storage.read(key: _apiKeyStorageKey);

  @override
  Future<void> saveApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await _storage.delete(key: _apiKeyStorageKey);
      return;
    }
    await _storage.write(key: _apiKeyStorageKey, value: trimmed);
  }

  @override
  Future<void> clearApiKey() => _storage.delete(key: _apiKeyStorageKey);
}

class GeminiAiRepository implements AiRepository {
  GeminiAiRepository({
    required this._keyStore,
    Dio? dio,
    this.maxSessionRequests = 20,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 20),
             ),
           );

  final ApiKeyStore _keyStore;
  final Dio _dio;
  final int maxSessionRequests;

  int _usedRequests = 0;
  final Map<String, String> _responseCache = {};

  static const _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent';

  static const systemPrompt =
      'Kamu asisten catatan kampus yang ramah. Jawab dalam Bahasa Indonesia secara ringkas maksimal 3 kalimat dan jangan meminta atau mengulangi data pribadi.';

  @override
  int get remainingQuota =>
      (maxSessionRequests - _usedRequests).clamp(0, maxSessionRequests);

  @override
  Future<({String? reply, Failure? failure})> ask({
    required String prompt,
    required List<String> noteTitles,
    bool forceOffline = false,
  }) async {
    if (forceOffline) {
      return (
        reply: null,
        failure: const NetworkFailure('Mode offline aktif.'),
      );
    }

    final cacheKey = '${prompt.toLowerCase()}|${noteTitles.join(',')}';
    final cached = _responseCache[cacheKey];
    if (cached != null) {
      return (reply: cached, failure: null);
    }

    if (_usedRequests >= maxSessionRequests) {
      return (
        reply: null,
        failure: const NetworkFailure(
          'Batas permintaan AI harian tercapai. Gunakan mode fallback lokal.',
        ),
      );
    }

    final apiKey = await _keyStore.readApiKey();
    if (apiKey == null || apiKey.trim().isEmpty) {
      return (
        reply: null,
        failure: const LocalFailure(
          'API key AI belum diatur. Buka Pengaturan API Key di pojok kanan atas.',
        ),
      );
    }

    try {
      _usedRequests++;
      final contextText = noteTitles.isEmpty
          ? 'Belum ada judul catatan.'
          : 'Daftar judul catatan (anonim): ${noteTitles.join('; ')}.';

      final response = await _dio.post<Map<String, dynamic>>(
        _endpoint,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey.trim(),
          },
        ),
        data: {
          'systemInstruction': {
            'parts': [
              {'text': systemPrompt},
            ],
          },
          'contents': [
            {
              'parts': [
                {'text': '$contextText\nPertanyaan pengguna: $prompt'},
              ],
            },
          ],
        },
      );

      final candidates = response.data?['candidates'];
      if (candidates is List && candidates.isNotEmpty) {
        final content = candidates.first['content'];
        final parts = content?['parts'];
        if (parts is List && parts.isNotEmpty) {
          final text = parts.first['text']?.toString().trim();
          if (text != null && text.isNotEmpty) {
            _responseCache[cacheKey] = text;
            return (reply: text, failure: null);
          }
        }
      }

      return (
        reply: null,
        failure: const NetworkFailure('Respons AI kosong atau tidak valid.'),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 429) {
        return (
          reply: null,
          failure: const NetworkFailure(
            'Rate limit API tercapai (429). Coba beberapa saat lagi.',
          ),
        );
      }
      return (
        reply: null,
        failure: NetworkFailure('Layanan AI sibuk (${status ?? e.type.name}).'),
      );
    } catch (e) {
      return (reply: null, failure: NetworkFailure('Gagal memanggil AI: $e'));
    }
  }
}
