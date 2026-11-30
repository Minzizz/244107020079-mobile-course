import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'messaging/push_service.dart';
import 'pages/announcement_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'providers/auth_provider.dart';
import 'routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    registerBackgroundHandler();
    firebaseReady = true;
  } catch (_) {
    // Jika google-services.json belum dipasang, aplikasi tetap berjalan
    // dengan fitur auth, secure storage, dan simulasi deep link.
  }

  runApp(
    ProviderScope(
      child: MyApp(firebaseReady: firebaseReady),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key, this.firebaseReady = false});

  final bool firebaseReady;

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  final _authRefreshListenable = ValueNotifier<int>(0);
  final _pushService = PushService();
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: AppRoutes.home,
      refreshListenable: _authRefreshListenable,
      redirect: (context, state) {
        final loggedIn = ref.read(authStateProvider).value ?? false;
        final goingLogin = state.matchedLocation == AppRoutes.login;
        if (!loggedIn && !goingLogin) return AppRoutes.login;
        if (loggedIn && goingLogin) return AppRoutes.home;
        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const LoginPage(),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => HomePage(
            firebaseReady: widget.firebaseReady,
            pushService: _pushService,
          ),
        ),
        GoRoute(
          path: AppRoutes.announcementPattern,
          builder: (_, state) => AnnouncementPage(
            id: state.pathParameters['id'] ?? '',
          ),
        ),
      ],
    );

    if (widget.firebaseReady) {
      Future.microtask(() async {
        await _pushService.initLocalNotifications(
          onSelectRoute: (route) => _router.go(route),
        );
        _pushService.listenForeground((route) => _router.go(route));
        await _pushService.handleTerminated((route) => _router.go(route));
      });
    }
  }

  @override
  void dispose() {
    _authRefreshListenable.dispose();
    _pushService.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<bool>>(authStateProvider, (_, _) {
      _authRefreshListenable.value++;
    });

    return MaterialApp.router(
      title: 'Campus Notify - Week 6',
      routerConfig: _router,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
    );
  }
}
