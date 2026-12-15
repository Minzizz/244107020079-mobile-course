import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/settings/presentation/providers/settings_providers.dart';
import 'routes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Batasi ukuran memcache gambar agar penggunaan RAM tetap terkendali.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 * 1024 * 1024;
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(settingsProvider.notifier).markOpenedNow());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(
      settingsProvider.select((s) => s.value?.darkMode ?? false),
    );

    return MaterialApp.router(
      title: 'Clean Notes Portfolio',
      routerConfig: appRouter,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
    );
  }
}
