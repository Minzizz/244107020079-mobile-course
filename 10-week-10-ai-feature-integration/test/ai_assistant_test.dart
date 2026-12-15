import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_notes/core/failures.dart';
import 'package:week7_clean_notes/features/ai_assistant/domain/repositories/ai_repository.dart';
import 'package:week7_clean_notes/features/ai_assistant/domain/usecases/ask_ai_assistant.dart';
import 'package:week7_clean_notes/features/ai_assistant/presentation/pages/ai_chat_page.dart';
import 'package:week7_clean_notes/features/ai_assistant/presentation/providers/ai_providers.dart';
import 'package:week7_clean_notes/features/notes/domain/entities/note.dart';
import 'package:week7_clean_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week7_clean_notes/features/settings/presentation/providers/settings_providers.dart';

import 'get_notes_test.dart';
import 'widget_test.dart';

class FakeApiKeyStore implements ApiKeyStore {
  String? _key;

  @override
  Future<void> clearApiKey() async => _key = null;

  @override
  Future<String?> readApiKey() async => _key;

  @override
  Future<void> saveApiKey(String key) async {
    _key = key.trim().isEmpty ? null : key.trim();
  }
}

class FakeAiRepository implements AiRepository {
  FakeAiRepository({this.reply, this.failure});

  final String? reply;
  final Failure? failure;
  String? lastPromptReceived;
  List<String> lastTitlesReceived = const [];

  @override
  int get remainingQuota => 19;

  @override
  Future<({String? reply, Failure? failure})> ask({
    required String prompt,
    required List<String> noteTitles,
    bool forceOffline = false,
  }) async {
    lastPromptReceived = prompt;
    lastTitlesReceived = noteTitles;
    if (failure != null) {
      return (reply: null, failure: failure);
    }
    return (reply: reply ?? 'Ringkasan AI berhasil.', failure: null);
  }
}

void main() {
  group('AskAiAssistant privacy & fallback', () {
    test(
      'menyaring email, NIK, nomor telepon, dan token sebelum dikirim ke AI',
      () async {
        final repo = FakeAiRepository(reply: 'Siap.');
        final useCase = AskAiAssistant(repo);

        await useCase.call(
          prompt: 'Tolong cek email aziz@polinema.ac.id NIK 3573012345678901 HP 081234567890 dan key AIzaSyAbcdefghijklmno123',
          noteTitles: ['Catatan 081298765432'],
        );

        expect(repo.lastPromptReceived, isNot(contains('aziz@polinema.ac.id')));
        expect(repo.lastPromptReceived, isNot(contains('3573012345678901')));
        expect(repo.lastPromptReceived, isNot(contains('081234567890')));
        expect(repo.lastPromptReceived, isNot(contains('AIzaSyAbcdef')));
        expect(repo.lastPromptReceived, contains('[EMAIL_DISAMARKAN]'));
        expect(repo.lastPromptReceived, contains('[ID_DISAMARKAN]'));
        expect(repo.lastPromptReceived, contains('[TELEPON_DISAMARKAN]'));
        expect(repo.lastPromptReceived, contains('[TOKEN_DISAMARKAN]'));
        expect(repo.lastTitlesReceived.first, contains('[TELEPON_DISAMARKAN]'));
      },
    );

    test('menolak prompt kosong tanpa memanggil repository', () async {
      final repo = FakeAiRepository(reply: 'Tidak terpanggil');
      final res = await AskAiAssistant(repo)
          .call(prompt: '   ', noteTitles: const []);
      expect(res.failure, isA<LocalFailure>());
      expect(repo.lastPromptReceived, isNull);
    });

    test(
      'memberikan fallback lokal saat API gagal atau mode offline aktif',
      () async {
        final repo = FakeAiRepository(
          failure: const NetworkFailure('Server AI sibuk (429).'),
        );
        final res = await AskAiAssistant(repo).call(
          prompt: 'Ringkas catatan saya',
          noteTitles: const ['Tugas Flutter', 'Jadwal UTS'],
        );
        expect(res.isFallback, isTrue);
        expect(res.reply, contains('Mode fallback lokal'));
        expect(res.reply, contains('Tugas Flutter'));
      },
    );
  });

  testWidgets(
    'AiChatPage menampilkan pesan pengguna dan balasan AI / fallback',
    (tester) async {
      final fakeNotes = FakeNoteRepository(
        items: [
          Note(id: 1, title: 'Ujian Mobile', updatedAt: DateTime(2026, 10, 26)),
        ],
      );
      final fakeKeyStore = FakeApiKeyStore();
      await fakeKeyStore.saveApiKey('dummy-key-for-test');
      final fakeAiRepo = FakeAiRepository(
        reply: 'Prioritas Anda adalah belajar untuk Ujian Mobile.',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            noteRepositoryProvider.overrideWithValue(fakeNotes),
            settingsRepositoryProvider.overrideWithValue(
              FakeSettingsRepository(),
            ),
            apiKeyStoreProvider.overrideWithValue(fakeKeyStore),
            aiRepositoryProvider.overrideWithValue(fakeAiRepo),
          ],
          child: const MaterialApp(home: AiChatPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Asisten Catatan AI'), findsOneWidget);
      expect(find.byKey(const Key('ai-missing-key-banner')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('ai-prompt-field')),
        'Apa prioritas saya?',
      );
      await tester.tap(find.byKey(const Key('ai-send-button')));
      await tester.pumpAndSettle();

      expect(find.text('Apa prioritas saya?'), findsOneWidget);
      expect(
        find.text('Prioritas Anda adalah belajar untuk Ujian Mobile.'),
        findsOneWidget,
      );
    },
  );
}
