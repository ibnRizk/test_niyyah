import '../../../core/storage/app_preferences.dart';
import '../domain/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._prefs);
  final AppPreferences _prefs;

  @override
  AppThemeMode get themeMode => AppThemeMode.values.firstWhere(
    (m) => m.name == _prefs.themeMode,
    orElse: () => AppThemeMode.system,
  );

  @override
  Future<void> setThemeMode(AppThemeMode mode) =>
      _prefs.setThemeMode(mode.name);

  @override
  String get languageCode => _prefs.languageCode;

  @override
  Future<void> setLanguageCode(String code) => _prefs.setLanguageCode(code);

  @override
  bool get onboardingDone => _prefs.onboardingDone;

  @override
  Future<void> completeOnboarding() => _prefs.setOnboardingDone();
}
