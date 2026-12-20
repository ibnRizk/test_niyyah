import 'package:flutter/material.dart';

/// Color tokens of the Niyyah design ("calm emerald with warm amber").
///
/// Read them with `context.colors` (see `theme_extensions.dart`).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textMuted,
    required this.quote,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.accent,
    required this.accentSoft,
    required this.danger,
    required this.navBackground,
    required this.navInactive,
    required this.navActive,
    required this.onNavActive,
    required this.heroBackground,
    required this.heroText,
    required this.heroMuted,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textMuted;

  /// Ink for Quran and hadith text.
  final Color quote;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color accent;
  final Color accentSoft;
  final Color danger;
  final Color navBackground;
  final Color navInactive;
  final Color navActive;
  final Color onNavActive;
  final Color heroBackground;
  final Color heroText;
  final Color heroMuted;

  static const light = AppColors(
    background: Color(0xFFF2F4F1),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF7F8F6),
    border: Color(0xFFE4E9E6),
    borderStrong: Color(0xFFD5DDD9),
    text: Color(0xFF0F1F1A),
    textMuted: Color(0xFF56675F),
    quote: Color(0xFF3E5049),
    primary: Color(0xFF0B5D4B),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFDCEBE5),
    accent: Color(0xFFB7791F),
    accentSoft: Color(0xFFFBEFD9),
    danger: Color(0xFFB4432A),
    navBackground: Color(0xFF0F1F1A),
    navInactive: Color(0xFFA9BBB4),
    navActive: Color(0xFFF2F4F1),
    onNavActive: Color(0xFF0F1F1A),
    heroBackground: Color(0xFF0B5D4B),
    heroText: Color(0xFFFFFFFF),
    heroMuted: Color(0xFFBFDDD3),
  );

  static const dark = AppColors(
    background: Color(0xFF0B1714),
    surface: Color(0xFF13241F),
    surfaceMuted: Color(0xFF0F1E1A),
    border: Color(0xFF223A33),
    borderStrong: Color(0xFF2A4139),
    text: Color(0xFFE8EFEC),
    textMuted: Color(0xFF9DB3AC),
    quote: Color(0xFFF3E7CC),
    primary: Color(0xFF5FC3A3),
    onPrimary: Color(0xFF0B1714),
    primarySoft: Color(0xFF173A31),
    accent: Color(0xFFF1C46F),
    accentSoft: Color(0xFF3A2E17),
    danger: Color(0xFFEF8A72),
    navBackground: Color(0xFF13241F),
    navInactive: Color(0xFF7F978F),
    navActive: Color(0xFF5FC3A3),
    onNavActive: Color(0xFF0B1714),
    heroBackground: Color(0xFF123F34),
    heroText: Color(0xFFF2F4F1),
    heroMuted: Color(0xFFA9CFC2),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      text: l(text, other.text),
      textMuted: l(textMuted, other.textMuted),
      quote: l(quote, other.quote),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primarySoft: l(primarySoft, other.primarySoft),
      accent: l(accent, other.accent),
      accentSoft: l(accentSoft, other.accentSoft),
      danger: l(danger, other.danger),
      navBackground: l(navBackground, other.navBackground),
      navInactive: l(navInactive, other.navInactive),
      navActive: l(navActive, other.navActive),
      onNavActive: l(onNavActive, other.onNavActive),
      heroBackground: l(heroBackground, other.heroBackground),
      heroText: l(heroText, other.heroText),
      heroMuted: l(heroMuted, other.heroMuted),
    );
  }
}

/// The tint and ink of a category tile, per theme brightness.
@immutable
class TonePair {
  const TonePair(this.background, this.foreground);
  final Color background;
  final Color foreground;
}

/// Category tones; the keys match `tone` in `assets/data/intentions.json`.
abstract final class CategoryTones {
  static const _light = <String, TonePair>{
    'amber': TonePair(Color(0xFFFBEFD9), Color(0xFF8A5A12)),
    'blue': TonePair(Color(0xFFE2ECF6), Color(0xFF2B5785)),
    'emerald': TonePair(Color(0xFFDCEBE5), Color(0xFF0B5D4B)),
    'violet': TonePair(Color(0xFFEDE5F5), Color(0xFF5B3D86)),
    'coral': TonePair(Color(0xFFF8E3DC), Color(0xFF9A3E22)),
    'olive': TonePair(Color(0xFFE6F0DA), Color(0xFF476B1E)),
    'teal': TonePair(Color(0xFFDDEFF0), Color(0xFF1F6468)),
    'rose': TonePair(Color(0xFFF6E1EA), Color(0xFF8C2F55)),
    'indigo': TonePair(Color(0xFFE3E6F7), Color(0xFF3A4596)),
    'plum': TonePair(Color(0xFFF1E2F0), Color(0xFF6E2C68)),
    'gold': TonePair(Color(0xFFF5ECDB), Color(0xFF7A5A23)),
  };

  static const _dark = <String, TonePair>{
    'amber': TonePair(Color(0xFF3A2E17), Color(0xFFF1C46F)),
    'blue': TonePair(Color(0xFF1B2A3B), Color(0xFF9CC3EC)),
    'emerald': TonePair(Color(0xFF173A31), Color(0xFF5FC3A3)),
    'violet': TonePair(Color(0xFF2C2340), Color(0xFFC7B1EA)),
    'coral': TonePair(Color(0xFF3D241D), Color(0xFFF0A58C)),
    'olive': TonePair(Color(0xFF27331B), Color(0xFFB5D58A)),
    'teal': TonePair(Color(0xFF173436), Color(0xFF8FD3D6)),
    'rose': TonePair(Color(0xFF3A1F2B), Color(0xFFEBA3C1)),
    'indigo': TonePair(Color(0xFF1F2340), Color(0xFFAAB3F0)),
    'plum': TonePair(Color(0xFF34203A), Color(0xFFDDA8D6)),
    'gold': TonePair(Color(0xFF362C1A), Color(0xFFD7BB83)),
  };

  static TonePair of(String tone, Brightness brightness) {
    final map = brightness == Brightness.dark ? _dark : _light;
    return map[tone] ?? map['emerald']!;
  }
}

/// Fixed colors of the logo, used where the brand shows the same in both
/// themes (splash, onboarding art, home widget).
abstract final class BrandColors {
  static const night = Color(0xFF0A2018);
  static const emerald = Color(0xFF0B5D4B);
  static const line = Color(0xFF1E5A47);
  static const gold = Color(0xFFD7BB83);
  static const goldDeep = Color(0xFFB8925A);
}
