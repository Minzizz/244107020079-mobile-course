import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../infrastructure/http_client.dart';
import '../../../notes/presentation/providers/notes_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/repositories/gemini_ai_repository.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../domain/usecases/ask_ai_assistant.dart';

final apiKeyStoreProvider = Provider<ApiKeyStore>((ref) {
  return SecureApiKeyStore();
});

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  return GeminiAiRepository(
    keyStore: ref.watch(apiKeyStoreProvider),
    dio: createJsonPlaceholderDio(),
  );
});

final askAiAssistantProvider = Provider<AskAiAssistant>((ref) {
  return AskAiAssistant(ref.watch(aiRepositoryProvider));
});

final hasApiKeyProvider = FutureProvider<bool>((ref) async {
  final key = await ref.watch(apiKeyStoreProvider).readApiKey();
  return key != null && key.trim().isNotEmpty;
});

class AiChatState {
  const AiChatState({
    this.messages = const [],
    this.isLoading = false,
    this.lastError,
  });

  final List<ChatMessage> messages;
  final bool isLoading;
  final String? lastError;

  AiChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    String? lastError,
    bool clearError = false,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class AiChatNotifier extends Notifier<AiChatState> {
  @override
  AiChatState build() => const AiChatState();

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.isLoading) return;

    final userMsg = ChatMessage(
      id: 'u-${DateTime.now().microsecondsSinceEpoch}',
      text: trimmed,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isLoading: true,
      clearError: true,
    );

    final notes = ref.read(notesProvider).value ?? [];
    final titles = notes.map((n) => n.title).toList(growable: false);
    final offline = ref.read(forceOfflineProvider);

    final result = await ref
        .read(askAiAssistantProvider)
        .call(prompt: trimmed, noteTitles: titles, forceOffline: offline);

    final replyText = result.reply.isNotEmpty
        ? result.reply
        : (result.failure?.message ?? 'Terjadi kesalahan.');

    final aiMsg = ChatMessage(
      id: 'a-${DateTime.now().microsecondsSinceEpoch}',
      text: replyText,
      isUser: false,
      timestamp: DateTime.now(),
      isFallback: result.isFallback,
    );

    state = state.copyWith(
      messages: [...state.messages, aiMsg],
      isLoading: false,
      lastError: result.failure?.message,
    );
  }

  void clearMessages() {
    state = const AiChatState();
  }
}

final aiChatProvider = NotifierProvider<AiChatNotifier, AiChatState>(
  AiChatNotifier.new,
);
