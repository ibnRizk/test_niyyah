import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/adhkar/data/adhkar_data_sources.dart';
import '../../features/adhkar/data/adhkar_repository_impl.dart';
import '../../features/adhkar/data/notification_adhkar_scheduler.dart';
import '../../features/adhkar/domain/adhkar.dart';
import '../../features/adhkar/presentation/cubit/adhkar_cubit.dart';
import '../../features/adhkar/presentation/cubit/adhkar_overview_cubit.dart';
import '../../features/adhkar/presentation/cubit/wird_intention_cubit.dart';
import '../../features/adhkar/presentation/cubit/adhkar_reminders_cubit.dart';
import '../../features/favorites/data/favorites_repository_impl.dart';
import '../../features/favorites/domain/favorites_repository.dart';
import '../../features/favorites/presentation/favorites_cubit.dart';
import '../../features/intentions/data/datasources/intentions_local_data_source.dart';
import '../../features/intentions/data/repositories/intentions_repository_impl.dart';
import '../../features/intentions/domain/repositories/intentions_repository.dart';
import '../../features/intentions/presentation/cubit/home_cubit.dart';
import '../../features/intentions/presentation/cubit/intention_session_cubit.dart';
import '../../features/intentions/presentation/cubit/library_cubit.dart';
import '../../features/journal/data/journal_repository_impl.dart';
import '../../features/journal/domain/repositories/journal_repository.dart';
import '../../features/journal/presentation/journey_cubit.dart';
import '../../features/reminders/data/notification_reminder_scheduler.dart';
import '../../features/reminders/data/reminders_repository_impl.dart';
import '../../features/reminders/domain/reminder.dart';
import '../../features/reminders/presentation/reminders_cubit.dart';
import '../../features/salawat/data/salawat_repository_impl.dart';
import '../../features/salawat/domain/salawat.dart';
import '../../features/salawat/presentation/salawat_cubit.dart';
import '../../features/settings/data/settings_repository_impl.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/settings/presentation/cubit/app_settings_cubit.dart';
import '../../features/sync/data/daily_stats_source.dart';
import '../../features/sync/data/device_repository_impl.dart';
import '../../features/sync/data/sync_repository_impl.dart';
import '../../features/sync/domain/app_config.dart';
import '../../features/sync/domain/sync_repository.dart';
import '../../features/sync/presentation/app_gate_cubit.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../network/cached_endpoint.dart';
import '../services/home_widget_service.dart';
import '../services/notification_service.dart';
import '../storage/app_database.dart';
import '../storage/legacy_data_migration.dart';
import '../storage/app_preferences.dart';
import '../utils/log.dart';

final sl = GetIt.instance;

/// The one place dependencies are registered.
Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  final appVersion = await _appVersion();
  final platform = Platform.isAndroid
      ? 'android'
      : Platform.isIOS
      ? 'ios'
      : null;
  CachedEndpoint endpoint(String path, String name) =>
      CachedEndpoint(sl(), prefs, path: path, name: name);
  AppConfig config() => sl<SyncRepository>().config;

  sl
    // Core
    ..registerSingleton<AppPreferences>(AppPreferences(prefs))
    ..registerLazySingleton<AppDatabase>(AppDatabase.new)
    ..registerLazySingleton<NotificationService>(NotificationService.new)
    ..registerLazySingleton<LegacyDataMigration>(
      () => LegacyDataMigration(
        sl(),
        prefs,
        cancelOldNotifications: sl<NotificationService>().cancelAll,
      ),
    )
    ..registerLazySingleton<HomeWidgetService>(HomeWidgetService.new)
    ..registerLazySingleton<TokenStorage>(TokenStorage.new)
    ..registerLazySingleton<ApiClient>(() => ApiClient(tokens: sl()))
    // Server copies (see docs/API.md in the backend)
    ..registerLazySingleton(
      () => RemoteStrings(endpoint(ApiEndpoints.strings, 'strings')),
    )
    ..registerLazySingleton(
      () => endpoint(ApiEndpoints.content, 'content'),
      instanceName: ApiEndpoints.content,
    )
    // Data sources
    ..registerLazySingleton(
      () => IntentionsAssetDataSource(
        remote: sl(instanceName: ApiEndpoints.content),
      ),
    )
    ..registerLazySingleton(() => CustomIntentionsDataSource(sl()))
    ..registerLazySingleton(() => JournalLocalDataSource(sl()))
    ..registerLazySingleton(
      () =>
          AdhkarAssetDataSource(remote: sl(instanceName: ApiEndpoints.content)),
    )
    ..registerLazySingleton(() => AdhkarProgressDataSource(sl()))
    ..registerLazySingleton(
      () => AdhkarReminderStore(
        prefs,
        defaults: (period) {
          final time = config().adhkarReminders[period.name];
          final fallback = AdhkarReminder.defaults(period);
          return time == null
              ? fallback
              : fallback.copyWith(hour: time.hour, minute: time.minute);
        },
      ),
    )
    ..registerLazySingleton(() => DailyStatsSource(sl(), prefs, sl()))
    ..registerLazySingleton<AdhkarReminderScheduler>(
      () => NotificationAdhkarScheduler(sl()),
    )
    ..registerLazySingleton<ReminderScheduler>(
      () => NotificationReminderScheduler(sl()),
    )
    // Repositories
    ..registerLazySingleton<SyncRepository>(
      () => SyncRepositoryImpl(
        config: endpoint(ApiEndpoints.config, 'config'),
        content: sl(instanceName: ApiEndpoints.content),
        strings: sl(),
        intentions: sl(),
        adhkar: sl(),
        prefs: prefs,
      ),
    )
    ..registerLazySingleton<DeviceRepository>(
      () => DeviceRepositoryImpl(
        api: sl(),
        prefs: prefs,
        stats: sl(),
        facts: () async {
          final notifications = sl<NotificationService>();
          return (
            platform: platform,
            appVersion: appVersion?.toString(),
            timezone: await notifications.localTimezone(),
            pushToken: await notifications.pushToken(),
            notificationsEnabled: await notifications.notificationsEnabled(),
          );
        },
      ),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(sl()),
    )
    ..registerLazySingleton<IntentionsRepository>(
      () => IntentionsRepositoryImpl(library: sl(), custom: sl()),
    )
    ..registerLazySingleton<JournalRepository>(
      () => JournalRepositoryImpl(sl()),
    )
    ..registerLazySingleton<FavoritesRepository>(
      () => FavoritesRepositoryImpl(sl()),
    )
    ..registerLazySingleton<RemindersRepository>(
      () => RemindersRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<SalawatRepository>(
      () => SalawatRepositoryImpl(
        prefs,
        onChanged: () =>
            sl<HomeWidgetService>().refresh(HomeWidgetKind.salawat),
        dailyGoal: () => config().salawatDailyGoal,
      ),
    )
    ..registerLazySingleton<AdhkarRepository>(
      () => AdhkarRepositoryImpl(
        adhkar: sl(),
        progress: sl(),
        reminders: sl(),
        scheduler: sl(),
      ),
    )
    // Cubits
    ..registerFactory(
      () => AppGateCubit(
        sl(),
        sl(),
        appVersion: appVersion,
        platform: platform ?? '',
      ),
    )
    ..registerFactory(() => AppSettingsCubit(sl()))
    ..registerFactory(() => FavoritesCubit(sl()))
    ..registerFactory(() => HomeCubit(sl(), sl()))
    ..registerFactory(() => LibraryCubit(sl()))
    ..registerFactory(() => JourneyCubit(sl(), sl()))
    ..registerFactory(() => RemindersCubit(sl(), sl()))
    ..registerFactoryParam<AdhkarCubit, AdhkarPeriod, void>(
      (period, _) => AdhkarCubit(sl(), period),
    )
    ..registerFactoryParam<WirdIntentionCubit, AdhkarPeriod, void>(
      (period, _) => WirdIntentionCubit(
        period: period,
        intentions: sl(),
        journal: sl(),
        adhkar: sl(),
      ),
    )
    ..registerFactory(() => AdhkarOverviewCubit(sl()))
    ..registerFactory(() => SalawatCubit(sl()))
    ..registerFactory(() => AdhkarRemindersCubit(sl()))
    ..registerFactoryParam<IntentionSessionCubit, String, void>(
      (categoryId, _) => IntentionSessionCubit(
        categoryId: categoryId,
        intentions: sl(),
        journal: sl(),
        preselected: config().preselectedIntentions,
      ),
    );
}

/// The installed version, or `null` where it can't be read (tests).
Future<AppVersion?> _appVersion() async {
  try {
    return AppVersion.tryParse((await PackageInfo.fromPlatform()).version);
  } catch (e) {
    Log.w('App version unavailable: $e');
    return null;
  }
}
