import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/error/api_result.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/log.dart';
import '../domain/sync_repository.dart';
import 'daily_stats_source.dart';

/// What the phone tells the server about this install. No name, email or
/// account: [platform] is `android` or `ios`, or `null` elsewhere.
typedef DeviceFacts = ({
  String? platform,
  String? appVersion,
  String? timezone,
  String? pushToken,
  bool notificationsEnabled,
});

class DeviceRepositoryImpl implements DeviceRepository {
  DeviceRepositoryImpl({
    required ApiClient api,
    required SharedPreferences prefs,
    required DailyStatsSource stats,
    required Future<DeviceFacts> Function() facts,
    DateTime Function()? clock,
    Random? random,
  }) : _api = api,
       _prefs = prefs,
       _stats = stats,
       _facts = facts,
       _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final ApiClient _api;
  final SharedPreferences _prefs;
  final DailyStatsSource _stats;
  final Future<DeviceFacts> Function() _facts;
  final DateTime Function() _clock;
  final Random _random;

  static const _idKey = 'device_id';

  /// The last day already reported (`yyyy-MM-dd`).
  static const _reportedKey = 'stats_reported_through';

  /// The server refuses days older than a week; one day spare for time zones.
  static const maxReportAge = 6;

  @override
  Future<String> deviceId() async {
    final saved = _prefs.getString(_idKey);
    if (saved != null) return saved;
    final id = _uuidV4();
    await _prefs.setString(_idKey, id);
    return id;
  }

  @override
  Future<ApiResult<void>> sync({required String languageCode}) =>
      guard(() async {
        final facts = await _facts();
        final platform = facts.platform;
        if (platform == null) return; // Only phones are registered.
        final id = await deviceId();
        await _api.post(
          ApiEndpoints.devices,
          body: {
            'device_id': id,
            'platform': platform,
            'locale': languageCode == 'en' ? 'en' : 'ar',
            'fcm_token': ?facts.pushToken,
            'app_version': ?facts.appVersion,
            'timezone': ?facts.timezone,
            'notifications_enabled': facts.notificationsEnabled,
          },
        );
        await _reportFinishedDays(id);
      });

  @override
  Future<void> recordPushOpened(String? pushId) async {
    final id = int.tryParse(pushId ?? '');
    if (id == null || id < 1) return;
    try {
      await _stats.recordPushOpened(id, _clock());
    } catch (e) {
      Log.w('Push open not recorded: $e');
    }
  }

  /// Sends every finished day not sent yet, oldest first. A failure stops
  /// here and the same days are tried again next time.
  Future<void> _reportFinishedDays(String id) async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final reported = DateTime.tryParse(_prefs.getString(_reportedKey) ?? '');
    if (reported == null) {
      // A new install starts reporting from today, not its past.
      await _markReported(DateTime(today.year, today.month, today.day - 1));
      return;
    }
    final oldest = DateTime(today.year, today.month, today.day - maxReportAge);
    var day = DateTime(reported.year, reported.month, reported.day + 1);
    if (day.isBefore(oldest)) day = oldest;
    while (day.isBefore(today)) {
      final counts = await _stats.collect(day);
      if (counts.isNotEmpty) {
        await _api.post(
          ApiEndpoints.stats,
          body: {'device_id': id, 'date': dayKey(day), ...counts},
        );
      }
      await _markReported(day);
      await _stats.forget(day);
      day = DateTime(day.year, day.month, day.day + 1);
    }
  }

  Future<void> _markReported(DateTime day) =>
      _prefs.setString(_reportedKey, dayKey(day));

  String _uuidV4() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // RFC 4122 variant
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
