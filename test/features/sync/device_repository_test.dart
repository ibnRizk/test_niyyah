import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/core/network/api_endpoints.dart';
import 'package:niyyah/core/storage/app_database.dart';
import 'package:niyyah/features/adhkar/data/adhkar_data_sources.dart';
import 'package:niyyah/features/sync/data/daily_stats_source.dart';
import 'package:niyyah/features/sync/data/device_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/fake_api.dart';

/// A morning wird of two adhkar.
class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(
    utf8.encode(
      jsonEncode({
        'morning': [
          {'id': 'm1', 'text': 'a', 'count': 1},
          {'id': 'm2', 'text': 'b', 'count': 3},
        ],
        'evening': [
          {'id': 'e1', 'text': 'c', 'count': 1},
        ],
      }),
    ),
  );
}

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  late Directory dir;
  late AppDatabase db;
  late SharedPreferences prefs;
  late FakeApi api;
  var now = DateTime(2026, 12, 20, 10);
  String? platform = 'android';

  DeviceRepositoryImpl repo() => DeviceRepositoryImpl(
    api: api,
    prefs: prefs,
    stats: DailyStatsSource(
      db,
      prefs,
      AdhkarAssetDataSource(bundle: _Bundle()),
    ),
    facts: () async => (
      platform: platform,
      appVersion: '1.0.0',
      timezone: 'Africa/Cairo',
      pushToken: 'token-1',
      notificationsEnabled: true,
    ),
    clock: () => now,
    random: Random(1),
  );

  List<Map<String, dynamic>> statsSent() => [
    for (final (path, body) in api.posts)
      if (path == ApiEndpoints.stats) body! as Map<String, dynamic>,
  ];

  Future<void> logIntentions(DateTime at, String category, int n) async =>
      (await db.database).insert(AppDatabase.journal, {
        'category_id': category,
        'intention_ids': List.generate(n, (i) => '${category}_$i').join(','),
        'created_at': at.millisecondsSinceEpoch,
      });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('device');
    await factory.setDatabasesPath(dir.path);
    db = AppDatabase(factory: factory);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    api = FakeApi();
    now = DateTime(2026, 12, 20, 10);
    platform = 'android';
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('the device id is a UUID v4 kept for good', () async {
    final id = await repo().deviceId();
    expect(
      id,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(await repo().deviceId(), id);
  });

  test('registration sends the install, with no personal data', () async {
    await repo().sync(languageCode: 'en');

    final (path, body) = api.posts.single;
    expect(path, ApiEndpoints.devices);
    expect(body, {
      'device_id': await repo().deviceId(),
      'platform': 'android',
      'locale': 'en',
      'fcm_token': 'token-1',
      'app_version': '1.0.0',
      'timezone': 'Africa/Cairo',
      'notifications_enabled': true,
    });
  });

  test('only phones are registered', () async {
    platform = null;
    await repo().sync(languageCode: 'ar');
    expect(api.posts, isEmpty);
  });

  test('a new install does not report its past', () async {
    await logIntentions(DateTime(2026, 12, 19, 9), 'food', 2);
    await repo().sync(languageCode: 'ar');
    expect(statsSent(), isEmpty);
  });

  group('after the first launch', () {
    setUp(() async => repo().sync(languageCode: 'ar'));

    test('a finished day is reported once, with its totals', () async {
      final day = DateTime(2026, 12, 20);
      await logIntentions(day.add(const Duration(hours: 8)), 'food', 2);
      await logIntentions(day.add(const Duration(hours: 13)), 'food', 1);
      await logIntentions(day.add(const Duration(hours: 20)), 'work', 1);
      final sql = await db.database;
      for (final (id, count) in [('m1', 1), ('m2', 3), ('e1', 0)]) {
        await sql.insert(AppDatabase.adhkarProgress, {
          'day': '2026-12-20',
          'period': id.startsWith('m') ? 'morning' : 'evening',
          'dhikr_id': id,
          'count': count,
        });
      }
      await prefs.setString('salawat_day', '2026-12-20');
      await prefs.setInt('salawat_today', 120);
      await repo().recordPushOpened('12');

      now = DateTime(2026, 12, 21, 9);
      await repo().sync(languageCode: 'ar');
      await repo().sync(languageCode: 'ar');

      expect(statsSent(), [
        {
          'device_id': await repo().deviceId(),
          'date': '2026-12-20',
          'intentions': {'food': 3, 'work': 1},
          'adhkar': {'morning': 1},
          'salawat': 120,
          'journal': 3,
          'push_opened': [12],
        },
      ]);
    });

    test('today is not reported before it ends', () async {
      await logIntentions(now, 'food', 1);
      await repo().sync(languageCode: 'ar');
      expect(statsSent(), isEmpty);
    });

    test('days with nothing to count send nothing', () async {
      now = DateTime(2026, 12, 23, 9);
      await repo().sync(languageCode: 'ar');
      expect(statsSent(), isEmpty);
    });

    test('a day that failed to send is sent next time', () async {
      await logIntentions(DateTime(2026, 12, 20, 8), 'food', 1);
      now = DateTime(2026, 12, 21, 9);
      api.offline = true;
      final failed = await repo().sync(languageCode: 'ar');
      expect(failed, isA<Failed<void>>());

      api.offline = false;
      await repo().sync(languageCode: 'ar');

      expect(statsSent().single['date'], '2026-12-20');
    });

    test('days older than the server accepts are skipped', () async {
      await logIntentions(DateTime(2026, 12, 20, 8), 'food', 1);
      await logIntentions(DateTime(2026, 12, 29, 8), 'work', 1);
      now = DateTime(2026, 12, 30, 9);

      await repo().sync(languageCode: 'ar');

      expect(statsSent().map((s) => s['date']), ['2026-12-29']);
    });
  });

  test('a push open without a valid id is not recorded', () async {
    await repo().recordPushOpened('abc');
    await repo().recordPushOpened(null);
    expect(prefs.getString('stats_push_opened'), isNull);
  });
}
