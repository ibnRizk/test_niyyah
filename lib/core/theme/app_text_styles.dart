import 'package:flutter/material.dart';

abstract final class AppFonts {
  /// Interface text.
  static const ui = 'IBMPlexSansArabic';

  /// Quran and hadith text only, so the evidence stands apart.
  static const quote = 'Amiri';
}

/// Type scale. Colors come from [AppColors] at the call site.
abstract final class AppTextStyles {
  static const display = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );
  static const title = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );
  static const headline = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.45,
  );
  static const label = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.4,
  );
  static const body = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );
  static const caption = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );
  static const quote = TextStyle(
    fontFamily: AppFonts.quote,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.75,
  );
  static const number = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.1,
  );
}
