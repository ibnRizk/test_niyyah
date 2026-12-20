import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'core/services/notification_service.dart';
import 'core/storage/legacy_data_migration.dart';
import 'core/utils/app_bloc_observer.dart';
import 'core/utils/log.dart';
import 'features/adhkar/domain/adhkar.dart';
import 'features/reminders/domain/reminder.dart';
import 'firebase_options.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Held until AnimatedSplash has the logo ready, so there is no blank frame.
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  await configureDependencies();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    Log.w('Firebase unavailable: $e');
  }
  await sl<NotificationService>().initialize();
  // Before the first frame, so settings moved from the old app apply now.
  await sl<LegacyDataMigration>().run();
  // Reminders scheduled before the local time zone was known were in UTC.
  unawaited(sl<RemindersRepository>().rescheduleAll());
  unawaited(sl<AdhkarRepository>().rescheduleReminders());

  if (kDebugMode) Bloc.observer = AppBlocObserver();
  runApp(const NiyyahApp());
}
