import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/core/localization/app_localizations.dart';
import 'package:niyyah/core/theme/app_theme.dart';
import 'package:niyyah/core/widgets/main_shell.dart';
import 'package:niyyah/features/sync/domain/app_config.dart';
import 'package:niyyah/features/sync/domain/sync_repository.dart';
import 'package:niyyah/features/sync/presentation/app_gate_cubit.dart';
import 'package:niyyah/features/sync/presentation/feature_gate.dart';

class _Sync implements SyncRepository {
  _Sync(this.config);

  @override
  AppConfig config;
  final _changes = StreamController<AppConfig>.broadcast();

  void push(AppConfig next) {
    config = next;
    _changes.add(next);
  }

  @override
  Stream<AppConfig> get configChanges => _changes.stream;

  @override
  Stream<void> get contentChanges => const Stream.empty();

  @override
  int get stringsRevision => 0;

  @override
  Map<String, String> textsFor(String languageCode) => const {};

  @override
  Future<ApiResult<bool>> refresh() async => const Success(false);

  @override
  AppVersion? get skippedVersion => null;

  @override
  Future<void> skipVersion(AppVersion version) async {}
}

class _Device implements DeviceRepository {
  @override
  Future<String> deviceId() async => 'id';

  @override
  Future<void> recordPushOpened(String? pushId) async {}

  @override
  Future<ApiResult<void>> sync({required String languageCode}) async =>
      const Success(null);
}

AppGateCubit _gate(_Sync sync) =>
    AppGateCubit(sync, _Device(), appVersion: null, platform: 'android');

void main() {
  group('FeatureGate', () {
    Widget app(AppGateCubit gate) => MaterialApp(
      home: BlocProvider.value(
        value: gate,
        child: FeatureGate(
          feature: (f) => f.salawat,
          otherwise: const Text('hidden'),
          child: const Text('salawat'),
        ),
      ),
    );

    testWidgets('shows the part while it is on', (tester) async {
      final gate = _gate(_Sync(AppConfig.defaults));
      await tester.pumpWidget(app(gate));
      expect(find.text('salawat'), findsOneWidget);
      // Real async: closing waits on streams the fake clock never runs.
      await tester.runAsync(gate.close);
    });

    testWidgets('hides it as soon as the dashboard turns it off', (
      tester,
    ) async {
      final sync = _Sync(AppConfig.defaults);
      final gate = _gate(sync);
      await tester.pumpWidget(app(gate));

      sync.push(const AppConfig(features: AppFeatures(salawat: false)));
      await tester.pump();

      expect(find.text('salawat'), findsNothing);
      expect(find.text('hidden'), findsOneWidget);
      // Real async: closing waits on streams the fake clock never runs.
      await tester.runAsync(gate.close);
    });
  });

  group('MainShell', () {
    // Each test loads the texts afresh, not from an earlier test's cache.
    setUp(rootBundle.clear);

    GoRouter router(Set<int> hidden, {String start = '/t0'}) => GoRouter(
      initialLocation: start,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => MainShell(shell: shell, hiddenTabs: hidden),
          branches: [
            for (var i = 0; i < 4; i++)
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/t$i', builder: (_, _) => Text('page $i')),
                ],
              ),
          ],
        ),
      ],
    );

    Future<void> pump(WidgetTester tester, GoRouter r) async {
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: r,
        ),
      );
      // The texts load from the asset bundle with real async.
      for (
        var i = 0;
        i < 50 && find.byType(MainShell).evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    String label(WidgetTester tester, String key) =>
        AppLocalizations.of(tester.element(find.byType(MainShell))).text(key);

    testWidgets('shows all four tabs by default', (tester) async {
      await pump(tester, router({}));
      expect(find.bySemanticsLabel(label(tester, 'tab_reminders')), findsOne);
    });

    testWidgets('a switched-off tab leaves the bar', (tester) async {
      await pump(tester, router({2}));
      expect(
        find.bySemanticsLabel(label(tester, 'tab_reminders')),
        findsNothing,
      );
      expect(find.bySemanticsLabel(label(tester, 'tab_journey')), findsOne);
    });

    testWidgets('standing on a switched-off tab goes to the first', (
      tester,
    ) async {
      await pump(tester, router({2}, start: '/t2'));
      expect(find.text('page 0'), findsOneWidget);
    });
  });
}
