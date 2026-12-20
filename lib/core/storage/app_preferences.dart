import 'package:shared_preferences/shared_preferences.dart';

/// Small key-value settings.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingDone = 'onboarding_done';
  static const _themeMode = 'theme_mode';
  static const _languageCode = 'language_code';

  bool get onboardingDone => _prefs.getBool(_onboardingDone) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_onboardingDone, true);

  /// `system`, `light` or `dark`.
  String get themeMode => _prefs.getString(_themeMode) ?? 'system';
  Future<void> setThemeMode(String value) =>
      _prefs.setString(_themeMode, value);

  String get languageCode => _prefs.getString(_languageCode) ?? 'ar';
  Future<void> setLanguageCode(String value) =>
      _prefs.setString(_languageCode, value);
}
