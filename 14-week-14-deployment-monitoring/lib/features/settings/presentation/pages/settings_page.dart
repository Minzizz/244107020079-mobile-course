import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../../../infrastructure/telemetry.dart';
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
          const Divider(),
          ListTile(
            key: const Key('beta-feedback-tile'),
            leading: const Icon(Icons.analytics_outlined),
            title: const Text('Kirim Event Beta Analytics'),
            subtitle: const Text(
              'Mencatat event non-sensitif (beta_feedback_sent) tanpa PII',
            ),
            onTap: () async {
              await ref
                  .read(telemetryServiceProvider)
                  .logEvent(
                    name: 'beta_feedback_sent',
                    parameters: {'screen_name': 'settings'},
                  );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Event Analytics beta_feedback_sent dicatat.'),
                ),
              );
            },
          ),
          ListTile(
            key: const Key('test-nonfatal-tile'),
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Uji Laporan Non-Fatal Crashlytics'),
            subtitle: const Text(
              'Mengirim error simulasi non-fatal untuk verifikasi telemetry',
            ),
            onTap: () async {
              await ref
                  .read(telemetryServiceProvider)
                  .recordNonFatalError(
                    StateError('Beta verification non-fatal error'),
                    StackTrace.current,
                    reason: 'beta_telemetry_check',
                  );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Error non-fatal uji dikirim ke telemetry.'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
