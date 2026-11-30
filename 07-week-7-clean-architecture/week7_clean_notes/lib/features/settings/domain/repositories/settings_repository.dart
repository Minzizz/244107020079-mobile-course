import '../../../../core/failures.dart';
import '../entities/app_settings.dart';

abstract class SettingsRepository {
  Future<({AppSettings settings, Failure? failure})> loadSettings();

  Future<Failure?> setDarkMode(bool value);

  Future<Failure?> markOpenedNow();
}
