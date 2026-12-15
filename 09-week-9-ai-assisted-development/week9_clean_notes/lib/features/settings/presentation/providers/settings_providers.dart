import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepositoryImpl(),
);

class ForceOfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void setOffline(bool value) => state = value;
}

final forceOfflineProvider = NotifierProvider<ForceOfflineNotifier, bool>(
  ForceOfflineNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final result = await ref.watch(settingsRepositoryProvider).loadSettings();
    if (result.failure != null) {
      throw Exception(result.failure!.message);
    }
    return result.settings;
  }

  Future<void> toggleDarkMode() async {
    final current = state.value ?? const AppSettings();
    final next = !current.darkMode;
    state = AsyncData(
      AppSettings(darkMode: next, lastOpenedAt: current.lastOpenedAt),
    );
    final failure = await ref
        .read(settingsRepositoryProvider)
        .setDarkMode(next);
    if (failure != null) {
      ref.invalidateSelf();
    }
  }

  Future<void> markOpenedNow() async {
    await ref.read(settingsRepositoryProvider).markOpenedNow();
    ref.invalidateSelf();
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
  retry: (retryCount, error) => null,
);
