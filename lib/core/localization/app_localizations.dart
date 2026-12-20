import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../utils/numerals.dart';

/// Texts for a language code that replace bundled ones (from the server).
typedef StringOverrides = Map<String, String> Function(String languageCode);

/// UI strings loaded from `lang/<code>.json`, with server edits on top.
class AppLocalizations {
  AppLocalizations(this.locale, this._strings);

  final Locale locale;
  final Map<String, String> _strings;

  static const supportedLocales = [Locale('ar'), Locale('en')];

  static const localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    _AppLocalizationsDelegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  /// Like [localizationsDelegates], with [overrides] on top of the bundled
  /// texts. The texts load again when [revision] changes.
  static List<LocalizationsDelegate<dynamic>> delegates({
    StringOverrides? overrides,
    int revision = 0,
  }) => [
    _AppLocalizationsDelegate(overrides: overrides, revision: revision),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  String get languageCode => locale.languageCode;

  /// The string for [key]; `{name}` placeholders are filled from [args].
  String text(String key, [Map<String, Object>? args]) {
    var value = _strings[key];
    if (value == null) {
      assert(false, 'Missing translation "$key" for $languageCode');
      return key;
    }
    args?.forEach((name, arg) {
      final shown = arg is num ? localizedNumber(arg, languageCode) : '$arg';
      value = value!.replaceAll('{$name}', shown);
    });
    return value!;
  }

  static Future<AppLocalizations> load(
    Locale locale, {
    StringOverrides? overrides,
  }) async {
    final raw = await rootBundle.loadString('lang/${locale.languageCode}.json');
    final map = (json.decode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v.toString()),
    );
    if (overrides != null) applyOverrides(map, overrides(locale.languageCode));
    return AppLocalizations(locale, map);
  }

  /// Puts [overrides] into [bundled], keeping only keys the app knows whose
  /// `{placeholders}` are unchanged, so an edit can't break a screen.
  @visibleForTesting
  static void applyOverrides(
    Map<String, String> bundled,
    Map<String, String> overrides,
  ) {
    overrides.forEach((key, value) {
      final original = bundled[key];
      if (original == null || value.trim().isEmpty) return;
      if (!setEquals(_placeholders(original), _placeholders(value))) return;
      bundled[key] = value;
    });
  }

  static Set<String> _placeholders(String text) =>
      RegExp(r'\{(\w+)\}').allMatches(text).map((m) => m[1]!).toSet();
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate({this.overrides, this.revision = 0});

  final StringOverrides? overrides;
  final int revision;

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<AppLocalizations> load(Locale locale) =>
      AppLocalizations.load(locale, overrides: overrides);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => old.revision != revision;
}

extension LocalizationContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Current language code (`ar` or `en`).
  String get lang => AppLocalizations.of(this).languageCode;

  /// Shortcut: `context.tr('key')`.
  String tr(String key, [Map<String, Object>? args]) =>
      AppLocalizations.of(this).text(key, args);

  /// A number in the current locale's digits.
  String numeral(num value, {int decimals = 0}) =>
      localizedNumber(value, lang, decimals: decimals);

  /// A time of day as the user's clock shows it, in the locale's digits.
  String clock(int hour, int minute) =>
      localizeDigits(TimeOfDay(hour: hour, minute: minute).format(this), lang);
}
