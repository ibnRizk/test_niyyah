import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../utils/log.dart';

@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  // Messages with a `notification` block are shown by the system.
}

/// Local reminders and push notifications.
///
/// Taps are published on [taps] as the payload map
/// (`{"type": "reminder", "category_id": "food"}`).
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _local = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _local;
  final _taps = StreamController<Map<String, dynamic>>.broadcast();
  Map<String, dynamic>? _launchPayload;
  bool _ready = false;

  static const _reminderChannel = AndroidNotificationChannel(
    'reminder_channel',
    'Intention reminders',
    description: 'Daily reminders to renew your intention.',
    importance: Importance.high,
  );

  static const _pushChannel = AndroidNotificationChannel(
    'high_importance_channel',
    'Announcements',
    description: 'Messages from Niyyah.',
    importance: Importance.high,
  );

  Stream<Map<String, dynamic>> get taps => _taps.stream;

  /// The payload of the notification that launched the app, read once.
  Map<String, dynamic>? takeLaunchPayload() {
    final p = _launchPayload;
    _launchPayload = null;
    return p;
  }

  Future<void> initialize() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    await _setLocalTimezone();

    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(_reminderChannel);
    await android?.createNotificationChannel(_pushChannel);

    await _local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => _emit(r.payload),
    );

    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _launchPayload = _decode(launch!.notificationResponse?.payload);
    }

    await _setupPush();
    _ready = true;
  }

  /// Asks for permission; call when the user first adds a reminder.
  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final android = _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    }
    final ios = _local
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  /// Shows [title]/[body] every day at [hour]:[minute] local time.
  Future<void> scheduleDaily({
    required String id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    Map<String, dynamic>? payload,
  }) async {
    await initialize();
    final now = DateTime.now();
    var at = DateTime(now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'reminder_channel',
        'Intention reminders',
        channelDescription: 'Daily reminders to renew your intention.',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );

    Future<void> schedule(AndroidScheduleMode mode) => _local.zonedSchedule(
      _idOf(id),
      title,
      body,
      tz.TZDateTime.from(at, tz.local),
      details,
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload == null ? null : json.encode(payload),
    );

    try {
      await schedule(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException catch (e) {
      if (e.code != 'exact_alarms_not_permitted') rethrow;
      await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  /// This install's push token, or `null` without Firebase.
  Future<String?> pushToken() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      Log.w('Push token unavailable: $e');
      return null;
    }
  }

  /// Emits whenever Firebase replaces the push token.
  Stream<String> get pushTokenChanges {
    try {
      return FirebaseMessaging.instance.onTokenRefresh;
    } catch (e) {
      Log.w('Push token changes unavailable: $e');
      return const Stream.empty();
    }
  }

  /// The phone's IANA time zone (e.g. `Africa/Cairo`), or `null`.
  Future<String?> localTimezone() async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {
      return null;
    }
  }

  /// Whether the system lets the app show notifications.
  Future<bool> notificationsEnabled() async {
    try {
      if (Platform.isAndroid) {
        final android = _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.areNotificationsEnabled() ?? false;
      }
      final ios = _local
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return (await ios?.checkPermissions())?.isEnabled ?? false;
    } catch (e) {
      Log.w('Notification permission unknown: $e');
      return false;
    }
  }

  Future<void> cancel(String id) => _local.cancel(_idOf(id));

  /// Removes every pending notification (used once when old data is moved).
  Future<void> cancelAll() => _local.cancelAll();

  /// Without this `tz.local` is UTC, so daily reminders drift with DST.
  Future<void> _setLocalTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      Log.w('Local timezone unavailable, using UTC: $e');
    }
  }

  Future<void> _setupPush() async {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      FirebaseMessaging.onMessage.listen(_showPush);
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _taps.add(m.data));
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _launchPayload = initial.data;
    } catch (e) {
      Log.w('Push setup skipped: $e');
    }
  }

  Future<void> _showPush(RemoteMessage message) async {
    final n = message.notification;
    if (n == null) return;
    await _local.show(
      n.hashCode,
      n.title,
      n.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'high_importance_channel',
          'Announcements',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(presentAlert: true),
      ),
      payload: json.encode(message.data),
    );
  }

  void _emit(String? payload) {
    final data = _decode(payload);
    if (data != null) _taps.add(data);
  }

  Map<String, dynamic>? _decode(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      return json.decode(payload) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Stable 31-bit id from a string id.
  static int _idOf(String id) {
    var hash = 0;
    for (final unit in id.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }
}
