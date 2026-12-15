import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/failures.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  static const _darkModeKey = 'dark_mode';
  static const _lastOpenedKey = 'last_opened_at';

  @override
  Future<({AppSettings settings, Failure? failure})> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        settings: AppSettings(
          darkMode: prefs.getBool(_darkModeKey) ?? false,
          lastOpenedAt: prefs.getString(_lastOpenedKey),
        ),
        failure: null,
      );
    } catch (e) {
      return (
        settings: const AppSettings(),
        failure: LocalFailure('Gagal membaca pengaturan: $e'),
      );
    }
  }

  @override
  Future<Failure?> setDarkMode(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkModeKey, value);
      return null;
    } catch (e) {
      return LocalFailure('Gagal menyimpan tema: $e');
    }
  }

  @override
  Future<Failure?> markOpenedNow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastOpenedKey, DateTime.now().toIso8601String());
      return null;
    } catch (e) {
      return LocalFailure('Gagal mencatat waktu buka: $e');
    }
  }
}
