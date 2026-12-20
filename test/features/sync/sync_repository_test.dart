import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/core/error/exceptions.dart';
import 'package:niyyah/core/localization/app_localizations.dart';
import 'package:niyyah/core/network/api_client.dart';
import 'package:niyyah/core/network/api_endpoints.dart';
import 'package:niyyah/core/network/cached_endpoint.dart';
import 'package:niyyah/features/adhkar/data/adhkar_data_sources.dart';
import 'package:niyyah/features/adhkar/domain/adhkar.dart';
import 'package:niyyah/features/intentions/data/datasources/intentions_local_data_source.dart';
import 'package:niyyah/features/sync/data/sync_repository_impl.dart';
import 'package:niyyah/features/sync/domain/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_api.dart';

Map<String, dynamic> _intentions(String id) => {
  'categories': [
    {
      'id': id,
      'icon': 'sunrise',
      'tone': 'amber',
      'title': {'ar': 'عنوان $id', 'en': 'Title $id'},
      'intentions': [
        {
          'id': '${id}_one',
          'title': {'ar': 'نية', 'en': 'Intention'},
        },
      ],
    },
  ],
};

Map<String, dynamic> _adhkar(String id) => {
  'morning': [
    {
      'id': id,
      'text': 'ذكر',
      'count': 3,
      'source': {'ar': 'مصدر', 'en': 'Source'},
    },
  ],
  'evening': <Object>[],
  'sleep': <Object>[],
};

/// The files bundled with the app.
class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final data = key.contains('adhkar')
        ? _adhkar('bundled_dhikr')
        : _intentions('bundled');
    return ByteData.sublistView(utf8.encode(jsonEncode(data)));
  }
}

void main() {
  late FakeApi api;
  late SharedPreferences prefs;
  late CachedEndpoint content;
  late IntentionsAssetDataSource intentions;
  late AdhkarAssetDataSource adhkar;
  late SyncRepositoryImpl repo;

  SyncRepositoryImpl build() {
    content = CachedEndpoint(
      api,
      prefs,
      path: ApiEndpoints.content,
      name: 'content',
    );
    intentions = IntentionsAssetDataSource(bundle: _Bundle(), remote: content);
    adhkar = AdhkarAssetDataSource(bundle: _Bundle(), remote: content);
    return SyncRepositoryImpl(
      config: CachedEndpoint(
        api,
        prefs,
        path: ApiEndpoints.config,
        name: 'config',
      ),
      content: content,
      strings: RemoteStrings(
        CachedEndpoint(api, prefs, path: ApiEndpoints.strings, name: 'strings'),
      ),
      intentions: intentions,
      adhkar: adhkar,
      prefs: prefs,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    api = FakeApi();
    repo = build();
  });

  group('offline', () {
    test('with nothing from the server the bundled content is used', () async {
      final categories = await intentions.load();
      expect(categories.single.id, 'bundled');
      expect(repo.config, AppConfig.defaults);
    });

    test('refresh fails when no part can be reached', () async {
      expect(await repo.refresh(), isA<Failed<bool>>());
    });
  });

  group('content', () {
    setUp(() {
      api.answers[ApiEndpoints.content] = (_) => Modified({
        'intentions': _intentions('server'),
        'adhkar': _adhkar('server_dhikr'),
      }, '"v1"');
    });

    test('new content replaces the bundled one at once', () async {
      expect((await intentions.load()).single.id, 'bundled');

      final result = await repo.refresh();

      expect(result, isA<Success<bool>>());
      expect((result as Success<bool>).data, isTrue);
      expect((await intentions.load()).single.id, 'server');
      expect(
        (await adhkar.load(AdhkarPeriod.morning)).single.id,
        'server_dhikr',
      );
    });

    test('screens are told that the content changed', () async {
      final told = expectLater(intentions.changes, emits(null));
      await repo.refresh();
      await told;
    });

    test('is kept on the phone for the next launch', () async {
      await repo.refresh();
      api.answers.clear(); // Offline now.

      final next = build();

      expect((await intentions.load()).single.id, 'server');
      expect(next.config, AppConfig.defaults);
    });

    test('the ETag is sent back and a 304 keeps the content', () async {
      await repo.refresh();
      api.answers[ApiEndpoints.content] = (_) => const NotModified();

      final result = await repo.refresh() as Success<bool>;

      expect(api.sentEtags[ApiEndpoints.content], '"v1"');
      expect(result.data, isFalse);
      expect((await intentions.load()).single.id, 'server');
    });

    test('unreadable content is refused and the old one kept', () async {
      await repo.refresh();
      api.answers[ApiEndpoints.content] = (_) => Modified({
        'intentions': {'categories': 'broken'},
        'adhkar': _adhkar('x'),
      }, '"v2"');

      await repo.refresh();

      expect((await intentions.load()).single.id, 'server');
      // The refused ETag is not kept either.
      api.answers[ApiEndpoints.content] = (_) => const NotModified();
      await repo.refresh();
      expect(api.sentEtags[ApiEndpoints.content], '"v1"');
    });
  });

  group('config', () {
    test('new settings are applied and announced', () async {
      api.answers[ApiEndpoints.config] = (_) => const Modified({
        'salawat': {'daily_goal': 33},
      }, '"c1"');
      final announced = expectLater(
        repo.configChanges.map((c) => c.salawatDailyGoal),
        emits(33),
      );

      await repo.refresh();

      await announced;
      expect(repo.config.salawatDailyGoal, 33);
    });

    test('one part failing does not hold back the others', () async {
      api.answers[ApiEndpoints.config] = (_) => const ServerException('500');
      api.answers[ApiEndpoints.strings] = (_) => const Modified({
        'ar': {'app_name': 'نية'},
        'en': {'app_name': 'Niyyah'},
      }, null);

      final result = await repo.refresh();

      expect(result, isA<Success<bool>>());
      expect(repo.stringsRevision, 1);
    });
  });

  group('skipped update', () {
    test('is remembered', () async {
      await repo.skipVersion(const AppVersion(1, 4, 0));
      expect(build().skippedVersion, const AppVersion(1, 4, 0));
    });
  });

  group('server texts', () {
    final bundled = {'title': 'عنوان', 'streak': '{n} أيام'};

    test('replace bundled texts with the same key', () {
      final texts = {...bundled};
      AppLocalizations.applyOverrides(texts, {'title': 'عنوان جديد'});
      expect(texts['title'], 'عنوان جديد');
    });

    test('keys the app does not have are ignored', () {
      final texts = {...bundled};
      AppLocalizations.applyOverrides(texts, {'unknown': 'x'});
      expect(texts.containsKey('unknown'), isFalse);
    });

    test('a text that changes the placeholders is ignored', () {
      final texts = {...bundled};
      AppLocalizations.applyOverrides(texts, {'streak': 'أيام متتالية'});
      expect(texts['streak'], '{n} أيام');
    });

    test('an empty text is ignored', () {
      final texts = {...bundled};
      AppLocalizations.applyOverrides(texts, {'title': '  '});
      expect(texts['title'], 'عنوان');
    });

    test('are read per language', () async {
      api.answers[ApiEndpoints.strings] = (_) => const Modified({
        'ar': {'title': 'عربي', 'n': 1},
        'en': {'title': 'English'},
      }, null);
      await repo.refresh();

      final strings = RemoteStrings(
        CachedEndpoint(api, prefs, path: ApiEndpoints.strings, name: 'strings'),
      );
      expect(strings.forLanguage('ar'), {'title': 'عربي'});
      expect(strings.forLanguage('fr'), isEmpty);
    });
  });
}
