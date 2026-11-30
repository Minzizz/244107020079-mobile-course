import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:week5_offline_notes/data/local/note.dart';
import 'package:week5_offline_notes/data/providers.dart';
import 'package:week5_offline_notes/main.dart';
import 'note_test.dart';

void main() {
  testWidgets('MyApp menampilkan daftar catatan dan badge belum tersinkron',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final fakeRepo = FakeNoteRepository(
      items: [
        Note(
          id: 1,
          title: 'Catatan Praktikum 5',
          body: 'Tes offline-first',
          updatedAt: DateTime(2026, 9, 18, 10, 0),
          dirty: true,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MyApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Offline Notes'), findsOneWidget);
    expect(find.text('Catatan Praktikum 5'), findsOneWidget);
    expect(find.text('belum tersinkron'), findsOneWidget);
  });
}
