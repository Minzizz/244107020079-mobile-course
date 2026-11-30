import 'package:campus_notify/main.dart';
import 'package:campus_notify/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'auth_push_test.dart';

void main() {
  testWidgets('Pengguna belum login diarahkan ke halaman login oleh GoRouter',
      (WidgetTester tester) async {
    final fakeStore = FakeTokenStore();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(fakeStore),
        ],
        child: const MyApp(firebaseReady: false),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Login Campus Notify'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
