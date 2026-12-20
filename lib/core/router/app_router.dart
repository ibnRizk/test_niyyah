import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/adhkar/domain/adhkar.dart';
import '../../features/adhkar/presentation/adhkar_screen.dart';
import '../../features/intentions/presentation/screens/home_screen.dart';
import '../../features/intentions/presentation/screens/intention_session_screen.dart';
import '../../features/intentions/presentation/screens/library_screen.dart';
import '../../features/journal/presentation/journey_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/reminders/presentation/reminders_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/sync/presentation/feature_gate.dart';
import '../widgets/main_shell.dart';

abstract final class AppRoutes {
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const library = '/library';
  static const reminders = '/reminders';
  static const journey = '/journey';
  static const settings = '/settings';
  static const about = '/about';

  /// The morning or evening wird; [period] is `morning` or `evening`.
  static String adhkar(String period) => '/adhkar/$period';

  /// The intentions of one action; [highlight] pre-selects one intention.
  static String intention(String categoryId, {String? highlight}) => Uri(
    path: '/intention/$categoryId',
    queryParameters: highlight == null ? null : {'highlight': highlight},
  ).toString();
}

/// A home widget link (`niyyah://…`) that reaches the router is not a page:
/// the widget launch handler opens its target, so the router stays on the
/// start screen instead of showing "page not found".
String? widgetLinkRedirect(Uri uri, {required bool onboardingDone}) {
  if (uri.scheme != 'niyyah') return null;
  return onboardingDone ? AppRoutes.home : AppRoutes.onboarding;
}

/// The branch of the reminders tab.
const remindersBranch = 2;

GoRouter createRouter({
  required bool onboardingDone,
  bool Function() adhkarEnabled = _always,
}) => GoRouter(
  initialLocation: onboardingDone ? AppRoutes.home : AppRoutes.onboarding,
  redirect: (_, state) =>
      widgetLinkRedirect(state.uri, onboardingDone: onboardingDone),
  routes: [
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (_, _) => const OnboardingScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => FeatureGate(
        feature: (f) => f.reminders,
        otherwise: MainShell(shell: shell, hiddenTabs: const {remindersBranch}),
        child: MainShell(shell: shell),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.library,
              builder: (_, _) => const LibraryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.reminders,
              builder: (_, _) => const RemindersScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.journey,
              builder: (_, _) => const JourneyScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/intention/:categoryId',
      pageBuilder: (_, state) => MaterialPage(
        key: state.pageKey,
        fullscreenDialog: true,
        child: IntentionSessionScreen(
          categoryId: state.pathParameters['categoryId']!,
          highlightId: state.uri.queryParameters['highlight'],
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.settings,
      builder: (_, _) => const SettingsScreen(),
    ),
    GoRoute(path: AppRoutes.about, builder: (_, _) => const AboutScreen()),
    GoRoute(
      path: '/adhkar/:period',
      redirect: (_, state) =>
          !adhkarEnabled() ||
              AdhkarPeriod.tryParse(state.pathParameters['period']) == null
          ? AppRoutes.home
          : null,
      builder: (_, state) => AdhkarScreen(
        period: AdhkarPeriod.tryParse(state.pathParameters['period'])!,
      ),
    ),
  ],
);

bool _always() => true;
