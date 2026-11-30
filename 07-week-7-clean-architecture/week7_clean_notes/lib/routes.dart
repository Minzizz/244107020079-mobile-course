import 'package:go_router/go_router.dart';
import 'features/notes/presentation/pages/note_detail_page.dart';
import 'features/notes/presentation/pages/notes_page.dart';
import 'features/posts/presentation/pages/posts_page.dart';
import 'features/settings/presentation/pages/settings_page.dart';

class AppRoutes {
  static const home = '/';
  static const notePattern = '/note/:id';
  static const posts = '/posts';
  static const settings = '/settings';
}

final appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (_, _) => const NotesPage(),
    ),
    GoRoute(
      path: AppRoutes.notePattern,
      builder: (_, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
        return NoteDetailPage(noteId: id);
      },
    ),
    GoRoute(
      path: AppRoutes.posts,
      builder: (_, _) => const PostsPage(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      builder: (_, _) => const SettingsPage(),
    ),
  ],
);
