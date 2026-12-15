import '../../../../core/failures.dart';
import '../repositories/ai_repository.dart';

class AskAiAssistant {
  const AskAiAssistant(this._repository);

  final AiRepository _repository;

  /// Menyaring data sensitif (NIK, telepon, email, token) sebelum dikirim ke API.
  static String redactSensitiveData(String input) {
    var sanitized = input;
    // Email
    sanitized = sanitized.replaceAll(
      RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
      '[EMAIL_DISAMARKAN]',
    );
    // Nomor telepon Indonesia (+62 / 08...) sebelum deteksi ID numerik 12-16 digit
    sanitized = sanitized.replaceAll(
      RegExp(r'(\+62|08)\d{7,12}'),
      '[TELEPON_DISAMARKAN]',
    );
    // Nomor 12-16 digit (NIK / rekening)
    sanitized = sanitized.replaceAll(
      RegExp(r'\b\d{12,16}\b'),
      '[ID_DISAMARKAN]',
    );
    // Token / API key umum (AIza..., sk-...)
    sanitized = sanitized.replaceAll(
      RegExp(r'(AIza[0-9A-Za-z\-_]{10,}|sk-[0-9A-Za-z]{10,})'),
      '[TOKEN_DISAMARKAN]',
    );
    return sanitized;
  }

  Future<({String reply, Failure? failure, bool isFallback})> call({
    required String prompt,
    required List<String> noteTitles,
    bool forceOffline = false,
  }) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) {
      return (
        reply: '',
        failure: const LocalFailure('Pertanyaan tidak boleh kosong.'),
        isFallback: false,
      );
    }

    final safePrompt = redactSensitiveData(trimmed);
    final safeTitles = noteTitles
        .take(10)
        .map(redactSensitiveData)
        .toList(growable: false);

    if (forceOffline) {
      return (
        reply: _buildLocalFallback(safeTitles),
        failure: const NetworkFailure(
          'Mode offline aktif. Menampilkan ringkasan lokal tanpa AI cloud.',
        ),
        isFallback: true,
      );
    }

    final result = await _repository.ask(
      prompt: safePrompt,
      noteTitles: safeTitles,
      forceOffline: forceOffline,
    );

    if (result.failure != null || result.reply == null) {
      return (
        reply: _buildLocalFallback(safeTitles),
        failure:
            result.failure ??
            const NetworkFailure('Layanan AI tidak merespons.'),
        isFallback: true,
      );
    }

    return (reply: result.reply!, failure: null, isFallback: false);
  }

  String _buildLocalFallback(List<String> noteTitles) {
    if (noteTitles.isEmpty) {
      return 'Mode fallback lokal: belum ada catatan tersimpan untuk diringkas.';
    }
    final preview = noteTitles.take(3).join(', ');
    return 'Mode fallback lokal (${noteTitles.length} catatan): topik teratas Anda adalah $preview.';
  }
}
