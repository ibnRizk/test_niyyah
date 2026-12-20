import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/settings_repository.dart';

class AppSettingsState extends Equatable {
  const AppSettingsState({required this.themeMode, required this.locale});

  final AppThemeMode themeMode;
  final Locale locale;

  ThemeMode get materialThemeMode => switch (themeMode) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };

  @override
  List<Object?> get props => [themeMode, locale];
}

/// App-wide theme and language.
class AppSettingsCubit extends Cubit<AppSettingsState> {
  AppSettingsCubit(this._repository)
    : super(
        AppSettingsState(
          themeMode: _repository.themeMode,
          locale: Locale(_repository.languageCode),
        ),
      );

  final SettingsRepository _repository;

  Future<void> setThemeMode(AppThemeMode mode) async {
    emit(AppSettingsState(themeMode: mode, locale: state.locale));
    await _repository.setThemeMode(mode);
  }

  Future<void> setLanguage(String code) async {
    emit(AppSettingsState(themeMode: state.themeMode, locale: Locale(code)));
    await _repository.setLanguageCode(code);
  }

  /// First launch: the look the user saw and kept becomes their choice, so
  /// the app does not change it by itself later with the phone's setting.
  Future<void> keepThemeShown(Brightness shown) async {
    if (state.themeMode != AppThemeMode.system) return;
    await setThemeMode(
      shown == Brightness.dark ? AppThemeMode.dark : AppThemeMode.light,
    );
  }

  Future<void> completeOnboarding() => _repository.completeOnboarding();
}
