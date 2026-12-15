import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_notes/core/failures.dart';
import 'package:week7_clean_notes/features/notes/domain/usecases/add_note.dart';
import 'package:week7_clean_notes/features/notes/domain/usecases/get_notes.dart';
import 'package:week7_clean_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week7_clean_notes/features/settings/presentation/providers/settings_providers.dart';
import 'package:week7_clean_notes/main.dart';

import 'get_notes_test.dart';
import 'widget_test.dart';

void main() {
  group('Unit QA: AddNote & GetNotes (Arrange-Act-Assert)', () {
    test('menerima judul valid dan menghapus spasi berlebih', () async {
      // Arrange
      final repo = FakeNoteRepository();
      final useCase = AddNote(repo);

      // Act
      final result = await useCase.call(
        title: '  Belajar Testing  ',
        body: '  Unit dan Widget  ',
      );

      // Assert
      expect(result.failure, isNull);
      expect(result.note?.title, 'Belajar Testing');
      expect(result.note?.body, 'Unit dan Widget');
    });

    test('menolak teks kosong atau hanya spasi', () async {
      // Arrange
      final repo = FakeNoteRepository();
      final useCase = AddNote(repo);

      // Act
      final emptyRes = await useCase.call(title: '');
      final spaceRes = await useCase.call(title: '     ');

      // Assert
      expect(emptyRes.failure, isA<LocalFailure>());
      expect(spaceRes.failure, isA<LocalFailure>());
      expect(repo.items, isEmpty);
    });

    test(
      'error repository tidak berubah diam-diam menjadi daftar kosong',
      () async {
        // Arrange
        final repo = FakeNoteRepository(fail: true);
        final useCase = GetNotes(repo);

        // Act
        final result = await useCase.call();

        // Assert
        expect(result.failure, isA<LocalFailure>());
        expect(result.failure?.message, contains('db locked'));
        expect(result.notes, isEmpty);
      },
    );
  });

  group('Widget QA: NotesPage states & interactions', () {
    testWidgets('menampilkan empty state awal saat belum ada catatan', (
      tester,
    ) async {
      final repo = FakeNoteRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            noteRepositoryProvider.overrideWithValue(repo),
            settingsRepositoryProvider.overrideWithValue(
              FakeSettingsRepository(),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada catatan. Ketuk + untuk menambah.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'menampilkan pesan error dan tombol Coba lagi saat fetch gagal',
      (tester) async {
        final repo = FakeNoteRepository(fail: true);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              noteRepositoryProvider.overrideWithValue(repo),
              settingsRepositoryProvider.overrideWithValue(
                FakeSettingsRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('db locked'), findsOneWidget);
        expect(find.text('Coba lagi'), findsOneWidget);
      },
    );

    testWidgets(
      'menambah catatan menolak judul kosong dan menyimpan catatan valid',
      (tester) async {
        final repo = FakeNoteRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              noteRepositoryProvider.overrideWithValue(repo),
              settingsRepositoryProvider.overrideWithValue(
                FakeSettingsRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Uji input tidak valid (judul kosong)
        await tester.tap(find.byKey(const Key('add-note-fab')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('note-save-button')));
        await tester.pumpAndSettle();

        expect(find.text('Judul catatan tidak boleh kosong.'), findsOneWidget);

        // Uji input valid
        await tester.tap(find.byKey(const Key('add-note-fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('note-title-field')),
          'Tugas Week 12',
        );
        await tester.enterText(
          find.byKey(const Key('note-body-field')),
          'Lengkapi integration test',
        );
        await tester.tap(find.byKey(const Key('note-save-button')));
        await tester.pumpAndSettle();

        expect(find.text('Tugas Week 12'), findsOneWidget);
        expect(find.text('Lengkapi integration test'), findsOneWidget);
      },
    );
  });
}
