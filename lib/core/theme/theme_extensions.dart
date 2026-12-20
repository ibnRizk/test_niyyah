import 'package:flutter/material.dart';

import 'app_colors.dart';

extension ThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  TonePair tone(String tone) =>
      CategoryTones.of(tone, Theme.of(this).brightness);
}
