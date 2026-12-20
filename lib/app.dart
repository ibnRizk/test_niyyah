import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'core/di/injection.dart';
import 'core/localization/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/services/home_widget_service.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/log.dart';
import 'core/widgets/animated_splash.dart';
import 'features/adhkar/domain/adhkar.dart';
import 'features/adhkar/presentation/wird_style.dart';
import 'features/favorites/presentation/favorites_cubit.dart';
import 'features/intentions/data/widget_slots_publisher.dart';
import 'features/settings/domain/settings_repository.dart';
import 'features/settings/presentation/cubit/app_settings_cubit.dart';
import 'features/sync/presentation/app_gate.dart';
import 'features/sync/presentation/app_gate_cubit.dart';

class NiyyahApp extends StatefulWidget {
  const NiyyahApp({super.key});

  @override
  State<NiyyahApp> createState() => _NiyyahAppState();
}

class _NiyyahAppState extends State<NiyyahApp> {
  late final GoRouter _router = createRouter(
    onboardingDone: sl<SettingsRepository>().onboardingDone,
    adhkarEnabled: () => _gate.state.config.features.adhkar,
  );
  final _subs = <StreamSubscription<Object?>>[];
  late final AppGateCubit _gate = sl<AppGateCubit>()..refresh(force: true);
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: _gate.refresh,
  );

  @override
  void initState() {
    super.initState();
    final notifications = sl<NotificationService>();
    _lifecycle; // Starts listening.
    _subs
      ..add(notifications.taps.listen(_openFromPayload))
      ..add(
        notifications.pushTokenChanges.listen(
          (_) => _gate.syncDevice(sl<SettingsRepository>().languageCode),
        ),
      )
      ..add(
        sl<HomeWidgetService>().launches.listen(
          _openFromWidget,
          onError: (Object e) => Log.w('Widget launch unavailable: $e'),
        ),
      );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final launch = notifications.takeLaunchPayload();
      if (launch != null) _openFromPayload(launch);
    });
  }

  void _openFromPayload(Map<String, dynamic> payload) {
    unawaited(_gate.recordPushOpened(payload['push_id']?.toString()));
    if (payload['type'] == 'adhkar') {
      _openWird(AdhkarPeriod.tryParse(payload['period'] as String?));
      return;
    }
    final id = payload['category_id'];
    if (id is String && id.isNotEmpty) _openCategory(id);
  }

  void _openFromWidget(WidgetLaunch launch) => switch (launch) {
    IntentionLaunch(:final categoryId) => _openCategory(categoryId),
    WirdLaunch(:final period) => _openWird(AdhkarPeriod.tryParse(period)),
  };

  void _openWird(AdhkarPeriod? period) {
    if (period == null || !sl<SettingsRepository>().onboardingDone) return;
    // Switched off from the dashboard: the app opens as usual.
    if (!_gate.state.config.features.adhkar) return;
    _router.push(AppRoutes.adhkar(period.name));
  }

  void _openCategory(String categoryId) {
    if (!sl<SettingsRepository>().onboardingDone) return;
    _router.push(AppRoutes.intention(categoryId));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _router.dispose();
    _lifecycle.dispose();
    _gate.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<AppSettingsCubit>()),
        BlocProvider(create: (_) => sl<FavoritesCubit>()..load()),
        BlocProvider.value(value: _gate),
      ],
      child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
        builder: (context, settings) =>
            BlocSelector<AppGateCubit, AppGateState, int>(
              selector: (s) => s.stringsRevision,
              builder: (context, stringsRevision) => MaterialApp.router(
                onGenerateTitle: (context) => context.tr('app_name'),
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: settings.materialThemeMode,
                locale: settings.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.delegates(
                  overrides: _gate.textsFor,
                  revision: stringsRevision,
                ),
                routerConfig: _router,
                builder: (context, child) => _LocaleSync(
                  locale: settings.locale,
                  child: AnimatedSplash(child: AppGate(child: child!)),
                ),
              ),
            ),
      ),
    );
  }
}

/// Refreshes the texts kept outside the app (home widget, adhkar
/// notifications) when the language changes.
class _LocaleSync extends StatefulWidget {
  const _LocaleSync({required this.locale, required this.child});
  final Locale locale;
  final Widget child;

  @override
  State<_LocaleSync> createState() => _LocaleSyncState();
}

class _LocaleSyncState extends State<_LocaleSync> {
  String? _published;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.lang;
    if (_published == code) return;
    _published = code;
    WidgetSlotsPublisher(sl(), sl()).publish(
      languageCode: code,
      wirdTitles: {
        for (final p in AdhkarPeriod.values) p.name: context.tr(p.titleKey),
      },
    );
    unawaited(
      sl<HomeWidgetService>().saveSalawatTexts({
        'title': context.tr('salawat_title'),
        'phrase': context.tr('salawat_phrase'),
        'start': context.tr('salawat_start'),
        'progress': context.tr('salawat_progress'),
        'goal_done': context.tr('salawat_goal_done'),
        'goal': '${context.read<AppGateCubit>().state.config.salawatDailyGoal}',
      }),
    );
    unawaited(_syncAdhkarReminders());
    // Registers the install (and its language) with the server.
    unawaited(context.read<AppGateCubit>().syncDevice(code));
  }

  Future<void> _syncAdhkarReminders() async {
    final adhkar = sl<AdhkarRepository>();
    await adhkar.applyReminderTexts(
      titles: {for (final p in AdhkarPeriod.values) p: context.tr(p.notifyKey)},
      body: context.tr('adhkar_notify_body'),
    );
    // New users are asked once onboarding ends, not over it.
    if (sl<SettingsRepository>().onboardingDone) {
      await adhkar.requestPermissionOnce();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
