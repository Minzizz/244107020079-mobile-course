import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:week4_api/data/models/post.dart';
import 'package:week4_api/data/providers.dart';
import 'package:week4_api/main.dart';
import 'post_test.dart';

void main() {
  testWidgets('MyApp renders PostListPage with AppBar title and mock items',
      (WidgetTester tester) async {
    final fakeRepo = FakePostRepository(
      items: [
        const Post(
          userId: 1,
          id: 1,
          title: 'Post Pertama',
          body: 'Deskripsi post pertama',
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          postRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MyApp(),
      ),
    );

    // Initial frame shows loading indicator or app bar
    expect(find.text('Posts API'), findsOneWidget);

    // Settle async operations
    await tester.pumpAndSettle();

    // Verify post item is rendered
    expect(find.text('Post Pertama'), findsOneWidget);
  });
}
