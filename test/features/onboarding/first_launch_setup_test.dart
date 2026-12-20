import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/localization/app_localizations.dart';
import 'package:niyyah/core/theme/app_theme.dart';
import 'package:niyyah/features/onboarding/widgets/first_launch_setup.dart';
import 'package:niyyah/features/settings/domain/settings_repository.dart';
import 'package:niyyah/features/settings/presentation/cubit/app_settings_cubit.dart';

/// A fresh install: Arabic, following the phone's look.
class _Settings implements SettingsRepository {
  @override
  AppThemeMode themeMode = AppThemeMode.system;
  @override
  String languageCode = 'ar';
  @override
  bool onboardingDone = false;

  @override
  Future<void> setThemeMode(AppThemeMode mode) async => themeMode = mode;
  @override
  Future<void> setLanguageCode(String code) async => languageCode = code;
  @override
  Future<void> completeOnboarding() async => onboardingDone = true;
}

void main() {
  group('AppSettingsCubit.keepThemeShown', () {
    test('saves the look on screen while it follows the phone', () async {
      final repo = _Settings();
      final cubit = AppSettingsCubit(repo);

      await cubit.keepThemeShown(Brightness.dark);

      expect(repo.themeMode, AppThemeMode.dark);
      expect(cubit.state.themeMode, AppThemeMode.dark);
    });

    test('never overrides a look the user chose', () async {
      final repo = _Settings()..themeMode = AppThemeMode.light;

      await AppSettingsCubit(repo).keepThemeShown(Brightness.dark);

      expect(repo.themeMode, AppThemeMode.light);
    });
  });

  group('FirstLaunchSetup', () {
    // Each test loads the texts afresh, not from an earlier test's cache.
    setUp(rootBundle.clear);

    late _Settings repo;
    late AppSettingsCubit cubit;
    late int continued;

    Future<void> pump(WidgetTester tester) async {
      repo = _Settings();
      cubit = AppSettingsCubit(repo);
      continued = 0;
      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
            builder: (_, s) => MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: s.materialThemeMode,
              locale: s.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                body: FirstLaunchSetup(onContinue: () => continued++),
              ),
            ),
          ),
        ),
      );
      await _settle(tester, 'أهلاً بك في نِيّة');
    }

    Brightness shownBrightness(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(FirstLaunchSetup))).brightness;

    // The option's own Semantics carries the selected state.
    bool isSelected(WidgetTester tester, String key) =>
        tester
            .widget<Semantics>(
              find
                  .descendant(
                    of: find.byKey(ValueKey(key)),
                    matching: find.byType(Semantics),
                  )
                  .first,
            )
            .properties
            .selected ==
        true;

    testWidgets('a new install opens in Arabic, on the phone\'s look', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pump(tester);

      expect(find.text('أهلاً بك في نِيّة'), findsOneWidget);
      expect(isSelected(tester, 'language_ar'), isTrue);
      expect(isSelected(tester, 'theme_dark'), isTrue);
      expect(isSelected(tester, 'theme_light'), isFalse);
    });

    testWidgets('choosing English switches the screen at once', (tester) async {
      await pump(tester);

      await tester.tap(find.byKey(const ValueKey('language_en')));
      await _settle(tester, 'Welcome to Niyyah');

      expect(repo.languageCode, 'en');
      expect(find.text('Welcome to Niyyah'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(FirstLaunchSetup))),
        TextDirection.ltr,
      );
    });

    testWidgets('choosing dark applies and is saved', (tester) async {
      await pump(tester);
      expect(shownBrightness(tester), Brightness.light);

      final dark = find.byKey(const ValueKey('theme_dark'));
      await tester.ensureVisible(dark);
      await tester.pumpAndSettle();
      await tester.tap(dark);
      await tester.pumpAndSettle();

      expect(repo.themeMode, AppThemeMode.dark);
      expect(shownBrightness(tester), Brightness.dark);
      expect(isSelected(tester, 'theme_dark'), isTrue);
    });

    testWidgets('continue keeps the look shown and moves on', (tester) async {
      await pump(tester);

      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();

      expect(repo.themeMode, AppThemeMode.light);
      expect(continued, 1);
    });
  });
}

/// The texts load from the asset bundle with real async: waits for [text].
Future<void> _settle(WidgetTester tester, String text) async {
  for (var i = 0; i < 50 && find.text(text).evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}
