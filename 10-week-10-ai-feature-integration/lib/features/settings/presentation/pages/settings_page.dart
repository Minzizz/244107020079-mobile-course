import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../providers/settings_providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final forceOffline = ref.watch(forceOfflineProvider);
    final darkMode = settingsAsync.value?.darkMode ?? false;
    final lastOpenedRaw = settingsAsync.value?.lastOpenedAt;
    final parsedLastOpened = lastOpenedRaw != null
        ? DateTime.tryParse(lastOpenedRaw)
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Tema Gelap (Dark Mode)'),
            subtitle: const Text('Disimpan lewat SettingsRepository'),
            value: darkMode,
            onChanged: settingsAsync.isLoading
                ? null
                : (_) => ref.read(settingsProvider.notifier).toggleDarkMode(),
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
            subtitle: Text(
              parsedLastOpened != null
                  ? formatTimestamp(parsedLastOpened)
                  : (lastOpenedRaw ?? 'Belum pernah dicatat'),
            ),
          ),
        ],
      ),
    );
  }
}
