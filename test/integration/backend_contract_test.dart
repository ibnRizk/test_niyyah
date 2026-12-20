// The app's real data layer against a running Niyyah backend: real Dio,
// cache, parsers and repositories; no fakes between the app and the server.
//
//   flutter test test/integration \
//     --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
//
// Skipped without API_BASE_URL. It registers one test install; delete it
// afterwards: its devices have app_version 0.0.0-test.
@Tags(['integration'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/core/localization/app_localizations.dart';
import 'package:niyyah/core/network/api_client.dart';
import 'package:niyyah/core/network/api_endpoints.dart';
import 'package:niyyah/core/network/cached_endpoint.dart';
import 'package:niyyah/core/storage/app_database.dart';
import 'package:niyyah/features/adhkar/data/adhkar_data_sources.dart';
import 'package:niyyah/features/adhkar/domain/adhkar.dart';
import 'package:niyyah/features/intentions/data/datasources/intentions_local_data_source.dart';
import 'package:niyyah/features/sync/data/app_config_json.dart';
import 'package:niyyah/features/sync/data/daily_stats_source.dart';
import 'package:niyyah/features/sync/data/device_repository_impl.dart';
import 'package:niyyah/features/sync/data/sync_repository_impl.dart';
import 'package:niyyah/features/sync/domain/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// No secure storage in tests, and the app API needs no token.
class _NoTokens extends TokenStorage {
  @override
  Future<String?> accessToken() async => null;
}

class _Layer {
  _Layer(this.prefs, {String? baseUrl}) {
    // After the client: its constructor sets the configured address.
    api = ApiClient(tokens: _NoTokens(), dio: dio);
    if (baseUrl != null) dio.options.baseUrl = baseUrl;
    content = CachedEndpoint(
      api,
      prefs,
      path: ApiEndpoints.content,
      name: 'content',
    );
    config = CachedEndpoint(
      api,
      prefs,
      path: ApiEndpoints.config,
      name: 'config',
    );
    strings = RemoteStrings(
      CachedEndpoint(api, prefs, path: ApiEndpoints.strings, name: 'strings'),
    );
    intentions = IntentionsAssetDataSource(remote: content);
    adhkar = AdhkarAssetDataSource(remote: content);
    sync = SyncRepositoryImpl(
      config: config,
      content: content,
      strings: strings,
      intentions: intentions,
      adhkar: adhkar,
      prefs: prefs,
    );
  }

  final SharedPreferences prefs;
  final dio = Dio();
  late final ApiClient api;
  late final CachedEndpoint content;
  late final CachedEndpoint config;
  late final RemoteStrings strings;
  late final IntentionsAssetDataSource intentions;
  late final AdhkarAssetDataSource adhkar;
  late final SyncRepositoryImpl sync;
}

Future<Map<String, dynamic>> _asset(String path) async =>
    jsonDecode(await rootBundle.loadString(path)) as Map<String, dynamic>;

void main() {
  const baseUrl = ApiClient.baseUrl;
  final skip = baseUrl.isEmpty ? 'needs --dart-define=API_BASE_URL' : null;

  TestWidgetsFlutterBinding.ensureInitialized();
  // The test binding answers every HTTP request with 400; this test talks
  // to the real server.
  HttpOverrides.global = null;
  sqfliteFfiInit();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('content, texts and config', () {
    test('the first refresh downloads all three', () async {
      final layer = _Layer(prefs);

      final result = await layer.sync.refresh();

      expect(result, isA<Success<bool>>());
      expect((result as Success<bool>).data, isTrue);
      expect(layer.content.cached, isNotNull);
      expect(layer.config.cached, isNotNull);
      expect(layer.strings.forLanguage('ar'), isNotEmpty);
    }, skip: skip);

    test('server content reads the same as the bundled content', () async {
      final layer = _Layer(prefs);
      await layer.sync.refresh();

      final fromServer = await layer.intentions.load();
      final bundled = IntentionsAssetDataSource.parseContent({
        'intentions': await _asset(IntentionsAssetDataSource.path),
      });

      expect(fromServer.map((c) => c.id), bundled.map((c) => c.id));
      expect(
        fromServer.expand((c) => c.intentions).map((i) => i.id),
        bundled.expand((c) => c.intentions).map((i) => i.id),
      );
      expect(fromServer, bundled, reason: 'texts, evidence and order match');

      final bundledAdhkar = AdhkarAssetDataSource.parse(
        await _asset(AdhkarAssetDataSource.path),
      );
      for (final period in AdhkarPeriod.values) {
        expect(
          await layer.adhkar.load(period),
          bundledAdhkar[period],
          reason: period.name,
        );
      }
    }, skip: skip);

    test('every server text applies to the app', () async {
      final layer = _Layer(prefs);
      await layer.sync.refresh();

      for (final lang in ['ar', 'en']) {
        final server = layer.strings.forLanguage(lang);
        final bundled = (await _asset(
          'lang/$lang.json',
        )).map((k, v) => MapEntry(k, v.toString()));
        final applied = Map.of(bundled);
        AppLocalizations.applyOverrides(applied, server);

        final known = server.keys.where(bundled.containsKey);
        final refused = [
          for (final key in known)
            if (applied[key] != server[key]) key,
        ];
        expect(refused, isEmpty, reason: '$lang texts the app refused');
        expect(known.length, bundled.length, reason: '$lang keys on server');
      }
    }, skip: skip);

    test('config parses into what the app uses', () async {
      final layer = _Layer(prefs);
      await layer.sync.refresh();

      final raw = layer.config.cached!;
      final config = layer.sync.config;

      expect(config, AppConfigJson.parse(raw));
      expect(config.salawatDailyGoal, raw['salawat']['daily_goal']);
      expect(config.maintenance, raw['maintenance']['enabled']);
      expect(config.features.adhkar, raw['features']['adhkar']);
      expect(
        config.reminderSuggestions.map((s) => s.categoryId),
        (raw['reminders']['suggestions'] as List).map((s) => s['category']),
      );
    }, skip: skip);

    test('a second refresh is all 304s and changes nothing', () async {
      final layer = _Layer(prefs);
      await layer.sync.refresh();
      final body = layer.prefs.getString('remote_content_body');

      final again = _Layer(prefs);
      final result = await again.sync.refresh();

      expect((result as Success<bool>).data, isFalse);
      expect(layer.prefs.getString('remote_content_body'), body);
    }, skip: skip);
  });

  group('when the server fails, the app keeps working', () {
    Future<void> expectBundledContentStillLoads(_Layer layer) async {
      expect((await layer.intentions.load()), isNotEmpty);
      expect(await layer.adhkar.load(AdhkarPeriod.morning), isNotEmpty);
      expect(layer.sync.config, AppConfig.defaults);
      expect(layer.strings.forLanguage('ar'), isEmpty);
    }

    test('server unreachable', () async {
      final layer = _Layer(prefs, baseUrl: 'http://127.0.0.1:9/api/v1');

      final result = await layer.sync.refresh();

      expect(result, isA<Failed<bool>>());
      await expectBundledContentStillLoads(layer);
    }, skip: skip);

    test('wrong address answering 404', () async {
      final layer = _Layer(prefs, baseUrl: '${baseUrl}x/v9');

      expect(await layer.sync.refresh(), isA<Failed<bool>>());
      await expectBundledContentStillLoads(layer);
    }, skip: skip);

    test('a page that is not the API (e.g. a captive portal)', () async {
      // The site root answers 200 with JSON that is not content or texts.
      final root = Uri.parse(baseUrl).replace(path: '/').toString();
      final layer = _Layer(prefs, baseUrl: root);
      for (final path in ['content', 'strings']) {
        layer.dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (o, h) => h.next(o..path = o.path == path ? '' : o.path),
          ),
        );
      }

      await layer.sync.refresh();

      expect(layer.content.cached, isNull, reason: 'bad content not kept');
      expect(await layer.intentions.load(), isNotEmpty);
    }, skip: skip);

    test('the last good download survives a later failure', () async {
      await _Layer(prefs).sync.refresh();

      final offline = _Layer(prefs, baseUrl: 'http://127.0.0.1:9/api/v1');
      expect(await offline.sync.refresh(), isA<Failed<bool>>());

      expect(offline.content.cached, isNotNull);
      expect(offline.strings.forLanguage('ar'), isNotEmpty);
      expect(await offline.intentions.load(), isNotEmpty);
    }, skip: skip);
  });

  group('install registration and stats', () {
    late Directory dir;
    late AppDatabase db;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('contract');
      await databaseFactoryFfi.setDatabasesPath(dir.path);
      db = AppDatabase(factory: databaseFactoryFfi);
    });

    tearDown(() async {
      await (await db.database).close();
      await dir.delete(recursive: true);
    });

    DeviceRepositoryImpl device(_Layer layer, {String? timezone}) =>
        DeviceRepositoryImpl(
          api: layer.api,
          prefs: prefs,
          stats: DailyStatsSource(db, prefs, layer.adhkar),
          facts: () async => (
            platform: 'android',
            appVersion: '0.0.0-test',
            timezone: timezone ?? 'Africa/Cairo',
            pushToken: null,
            notificationsEnabled: true,
          ),
        );

    test('registers, then reports finished days once', () async {
      final layer = _Layer(prefs);
      final repo = device(layer);

      expect(await repo.sync(languageCode: 'ar'), isA<Success<void>>());
      expect(prefs.getString('device_id'), isNotNull);

      // Pretend it last reported three days ago and was used yesterday.
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 12);
      await prefs.setString(
        'stats_reported_through',
        DateTime(
          now.year,
          now.month,
          now.day - 3,
        ).toIso8601String().substring(0, 10),
      );
      await (await db.database).insert(AppDatabase.journal, {
        'category_id': 'food',
        'intention_ids': 'food_1,food_2',
        'created_at': yesterday.millisecondsSinceEpoch,
      });

      final result = await repo.sync(languageCode: 'en');

      expect(result, isA<Success<void>>(), reason: '$result');
      expect(
        prefs.getString('stats_reported_through'),
        DateTime(
          now.year,
          now.month,
          now.day - 1,
        ).toIso8601String().substring(0, 10),
      );
    }, skip: skip);

    test('an Android legacy timezone still registers', () async {
      final repo = device(_Layer(prefs), timezone: 'Asia/Calcutta');

      expect(await repo.sync(languageCode: 'ar'), isA<Success<void>>());
    }, skip: skip);
  });
}
