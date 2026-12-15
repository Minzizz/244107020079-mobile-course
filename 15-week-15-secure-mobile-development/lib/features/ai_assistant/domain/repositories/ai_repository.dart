import '../../../../core/failures.dart';

abstract interface class ApiKeyStore {
  Future<String?> readApiKey();
  Future<void> saveApiKey(String key);
  Future<void> clearApiKey();
}

abstract interface class AiRepository {
  int get remainingQuota;

  Future<({String? reply, Failure? failure})> ask({
    required String prompt,
    required List<String> noteTitles,
    bool forceOffline = false,
  });
}
