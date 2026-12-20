enum AppThemeMode { system, light, dark }

abstract interface class SettingsRepository {
  AppThemeMode get themeMode;
  Future<void> setThemeMode(AppThemeMode mode);

  String get languageCode;
  Future<void> setLanguageCode(String code);

  bool get onboardingDone;
  Future<void> completeOnboarding();
}
