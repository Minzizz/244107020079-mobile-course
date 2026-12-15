import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_notes/features/notes/domain/entities/note.dart';
import 'package:week7_clean_notes/features/notes/domain/usecases/filter_notes.dart';
import 'package:week7_clean_notes/features/notes/presentation/providers/notes_providers.dart';
import 'package:week7_clean_notes/features/settings/presentation/providers/settings_providers.dart';
import 'package:week7_clean_notes/main.dart';

import 'get_notes_test.dart';
import 'widget_test.dart';

void main() {
  group('FilterNotes use case', () {
    const filter = FilterNotes();
    final sampleNotes = [
      Note(
        id: 1,
        title: 'Belanja Bulanan',
        body: 'Beras, telur, dan kopi',
        updatedAt: DateTime(2026, 10, 18),
      ),
      Note(
        id: 2,
        title: 'Tugas Kuliah Mobile',
        body: 'Kerjakan belanja komponen Flutter',
        updatedAt: DateTime(2026, 10, 18),
      ),
      Note(
        id: 3,
        title: 'Jadwal Rapat',
        body: 'Diskusi Clean Architecture',
        updatedAt: DateTime(2026, 10, 18),
      ),
    ];

    test('filter abaikan huruf besar/kecil dan spasi', () {
      final result = filter(sampleNotes, '  BELANJA ');
      expect(result, hasLength(2));
      expect(result.map((n) => n.id), containsAll([1, 2]));
    });

    test('query kosong mengembalikan semua catatan', () {
      expect(filter(sampleNotes, '   '), hasLength(3));
    });

    test('query tak cocok kembalikan kosong', () {
      expect(filter(sampleNotes, 'zzz-tak-ada'), isEmpty);
    });
  });

  testWidgets(
    'Search notes menampilkan hasil cocok dan empty state saat tak cocok',
    (tester) async {
      final fakeNotes = FakeNoteRepository(
        items: [
          Note(
            id: 1,
            title: 'Belanja Kampus',
            body: 'Buku catatan',
            updatedAt: DateTime(2026, 10, 18),
          ),
          Note(
            id: 2,
            title: 'Rapat Himpunan',
            body: 'Agenda semester',
            updatedAt: DateTime(2026, 10, 18),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            noteRepositoryProvider.overrideWithValue(fakeNotes),
            settingsRepositoryProvider.overrideWithValue(
              FakeSettingsRepository(),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belanja Kampus'), findsOneWidget);
      expect(find.text('Rapat Himpunan'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('notes-search-field')),
        'belanja',
      );
      await tester.pumpAndSettle();

      expect(find.text('Belanja Kampus'), findsOneWidget);
      expect(find.text('Rapat Himpunan'), findsNothing);

      await tester.enterText(
        find.byKey(const Key('notes-search-field')),
        'zzz-tidak-ada',
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Tidak ada catatan yang cocok dengan "zzz-tidak-ada".'),
        findsOneWidget,
      );

      await tester.tap(find.text('Reset Pencarian'));
      await tester.pumpAndSettle();

      expect(find.text('Belanja Kampus'), findsOneWidget);
      expect(find.text('Rapat Himpunan'), findsOneWidget);
    },
  );
}
