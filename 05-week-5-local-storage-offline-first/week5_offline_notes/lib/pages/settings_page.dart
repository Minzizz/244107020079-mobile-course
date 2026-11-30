import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkModeAsync = ref.watch(darkModeProvider);
    final lastOpenedAsync = ref.watch(lastOpenedProvider);
    final forceOffline = ref.watch(forceOfflineProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Tema Gelap (Dark Mode)'),
            subtitle: const Text('Disimpan di SharedPreferences'),
            value: darkModeAsync.value ?? false,
            onChanged: darkModeAsync.isLoading
                ? null
                : (_) => ref.read(darkModeProvider.notifier).toggle(),
          ),
          SwitchListTile(
            title: const Text('Simulasi Offline (forceOffline)'),
            subtitle: const Text('Memblokir sinkronisasi & fetch jaringan'),
            value: forceOffline,
            onChanged: (value) =>
                ref.read(forceOfflineProvider.notifier).setOffline(value),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Terakhir dibuka'),
            subtitle: lastOpenedAsync.when(
              loading: () => const Text('Memuat...'),
              error: (err, _) => Text('Gagal membaca: $err'),
              data: (value) {
                if (value == null) return const Text('Belum pernah dicatat');
                final parsed = DateTime.tryParse(value)?.toLocal();
                return Text(
                  parsed != null ? parsed.toString().substring(0, 19) : value,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
