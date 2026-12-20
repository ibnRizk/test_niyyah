import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/core/storage/app_database.dart';
import 'package:niyyah/features/adhkar/data/adhkar_data_sources.dart';
import 'package:niyyah/features/adhkar/data/adhkar_repository_impl.dart';
import 'package:niyyah/features/adhkar/domain/adhkar.dart';
import 'package:niyyah/features/adhkar/presentation/cubit/adhkar_cubit.dart';
import 'package:niyyah/features/intentions/domain/entities/intention.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(utf8.encode(_json));

  static final _json = jsonEncode({
    'morning': [
      {
        'id': 'a',
        'text': 'x',
        'count': 1,
        'source': {'ar': 'م', 'en': 'M'},
      },
      {
        'id': 'b',
        'text': 'y',
        'count': 3,
        'source': {'ar': 'م', 'en': 'M'},
      },
    ],
    'evening': [
      {
        'id': 'c',
        'text': 'z',
        'count': 1,
        'source': {'ar': 'م', 'en': 'M'},
      },
    ],
  });
}

class _Scheduler implements AdhkarReminderScheduler {
  final scheduled = <AdhkarPeriod>[];
  final cancelled = <AdhkarPeriod>[];
  var permissionRequests = 0;
  @override
  Future<bool> ensurePermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> schedule(AdhkarReminder r) async => scheduled.add(r.period);
  @override
  Future<void> cancel(AdhkarPeriod period) async => cancelled.add(period);
}

const _dhikr3 = Dhikr(
  id: 'b',
  text: 'y',
  count: 3,
  source: LocalizedText.same(''),
);

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  group('WirdProgress', () {
    const one = Dhikr(
      id: 'a',
      text: 'x',
      count: 1,
      source: LocalizedText.same(''),
    );

    test('a dhikr is done once its count is reached', () {
      const progress = WirdProgress(
        period: AdhkarPeriod.morning,
        counts: {'a': 1, 'b': 2},
      );
      expect(progress.isDone(one), isTrue);
      expect(progress.isDone(_dhikr3), isFalse);
      expect(progress.doneCount([one, _dhikr3]), 1);
      expect(progress.fraction([one, _dhikr3]), 0.5);
      expect(progress.isComplete([one, _dhikr3]), isFalse);
    });

    test('an empty wird is never complete', () {
      const progress = WirdProgress(period: AdhkarPeriod.morning);
      expect(progress.isComplete(const []), isFalse);
      expect(progress.fraction(const []), 0);
    });
  });

  group('suggestedAt', () {
    test('morning before noon, evening from Asr, none at midday', () {
      expect(
        AdhkarPeriod.suggestedAt(DateTime(2026, 1, 1, 6)),
        AdhkarPeriod.morning,
      );
      expect(AdhkarPeriod.suggestedAt(DateTime(2026, 1, 1, 13)), isNull);
      expect(
        AdhkarPeriod.suggestedAt(DateTime(2026, 1, 1, 17)),
        AdhkarPeriod.evening,
      );
    });
  });

  group('repository and cubit', () {
    late Directory dir;
    late AppDatabase db;
    late _Scheduler scheduler;
    late SharedPreferences prefs;
    var now = DateTime(2026, 12, 17, 7);

    AdhkarRepositoryImpl repo() => AdhkarRepositoryImpl(
      adhkar: AdhkarAssetDataSource(bundle: _Bundle()),
      progress: AdhkarProgressDataSource(db),
      reminders: AdhkarReminderStore(prefs),
      scheduler: scheduler,
      clock: () => now,
    );

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('adhkar');
      await factory.setDatabasesPath(dir.path);
      db = AppDatabase(factory: factory);
      scheduler = _Scheduler();
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      now = DateTime(2026, 12, 17, 7);
    });

    tearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });

    test('counts are kept for the day and start over the next day', () async {
      final r = repo();
      await r.saveCount(AdhkarPeriod.morning, 'b', 2);
      final today = await r.getProgress(AdhkarPeriod.morning);
      expect((today as Success<WirdProgress>).data.countOf('b'), 2);

      now = DateTime(2026, 12, 18, 7);
      final tomorrow = await r.getProgress(AdhkarPeriod.morning);
      expect((tomorrow as Success<WirdProgress>).data.counts, isEmpty);
    });

    test('summaries report done items per wird', () async {
      final r = repo();
      await r.saveCount(AdhkarPeriod.morning, 'a', 1);
      await r.saveCount(AdhkarPeriod.morning, 'b', 1);
      final result = await r.getSummaries() as Success<List<WirdSummary>>;
      final morning = result.data.firstWhere(
        (s) => s.period == AdhkarPeriod.morning,
      );
      expect((morning.done, morning.total), (1, 2));
    });

    test(
      'a saved reminder is scheduled; a disabled one is cancelled',
      () async {
        final r = repo();
        await r.saveReminder(
          AdhkarReminder.defaults(
            AdhkarPeriod.morning,
          ).copyWith(enabled: true, title: 'T', body: 'B'),
        );
        await r.saveReminder(
          AdhkarReminder.defaults(
            AdhkarPeriod.evening,
          ).copyWith(enabled: false),
        );
        expect(scheduler.scheduled, [AdhkarPeriod.morning]);
        expect(scheduler.cancelled, [AdhkarPeriod.evening]);
        final stored = await r.getReminder(AdhkarPeriod.morning);
        expect((stored as Success<AdhkarReminder>).data.enabled, isTrue);
      },
    );

    test('reminders are on by default', () async {
      final r = repo();
      for (final p in AdhkarPeriod.values) {
        final stored = await r.getReminder(p) as Success<AdhkarReminder>;
        expect(stored.data.enabled, isTrue);
      }
    });

    test('applying texts schedules the default reminders', () async {
      await repo().applyReminderTexts(
        titles: {
          AdhkarPeriod.morning: 'M',
          AdhkarPeriod.evening: 'E',
          AdhkarPeriod.sleep: 'S',
        },
        body: 'B',
      );
      expect(scheduler.scheduled, AdhkarPeriod.values);
      final stored = AdhkarReminderStore(prefs).read(AdhkarPeriod.evening);
      expect((stored.title, stored.body), ('E', 'B'));
    });

    test('applying texts keeps a reminder the user turned off', () async {
      final r = repo();
      await r.saveReminder(
        AdhkarReminder.defaults(AdhkarPeriod.evening).copyWith(enabled: false),
      );
      scheduler.cancelled.clear();
      await r.applyReminderTexts(
        titles: {
          AdhkarPeriod.morning: 'M',
          AdhkarPeriod.evening: 'E',
          AdhkarPeriod.sleep: 'S',
        },
        body: 'B',
      );
      expect(scheduler.scheduled, [AdhkarPeriod.morning, AdhkarPeriod.sleep]);
      expect(
        AdhkarReminderStore(prefs).read(AdhkarPeriod.evening).enabled,
        isFalse,
      );
    });

    test('a reminder without texts is not cancelled on start', () async {
      await repo().rescheduleReminders();
      expect(scheduler.cancelled, isEmpty);
    });

    test('intended before the wird lasts for the day only', () async {
      final r = repo();
      await r.markIntendedToday(AdhkarPeriod.morning);
      expect(await r.isIntendedToday(AdhkarPeriod.morning), isTrue);
      expect(await r.isIntendedToday(AdhkarPeriod.evening), isFalse);
      now = DateTime(2026, 12, 18, 7);
      expect(await r.isIntendedToday(AdhkarPeriod.morning), isFalse);
    });

    test('the permission is requested only once', () async {
      final r = repo();
      await r.requestPermissionOnce();
      await r.requestPermissionOnce();
      expect(scheduler.permissionRequests, 1);
    });

    test('taps stop at the count and flag the completed dhikr', () async {
      final cubit = AdhkarCubit(repo(), AdhkarPeriod.morning);
      await cubit.load();
      for (var i = 0; i < 5; i++) {
        await cubit.tap('b');
      }
      final s = cubit.state as AdhkarReady;
      expect(s.progress.countOf('b'), 3);
      expect(s.complete, isFalse);

      await cubit.tap('a');
      final done = cubit.state as AdhkarReady;
      expect(done.justCompleted, 'a');
      expect(done.complete, isTrue);
      await cubit.close();
    });

    test('reset starts the wird over', () async {
      final cubit = AdhkarCubit(repo(), AdhkarPeriod.morning);
      await cubit.load();
      await cubit.tap('a');
      await cubit.resetAll();
      await cubit.load();
      expect((cubit.state as AdhkarReady).progress.counts, isEmpty);
      await cubit.close();
    });
  });

  test('an existing version 1 database gains the progress table', () async {
    final dir = await Directory.systemTemp.createTemp('adhkar_upgrade');
    await factory.setDatabasesPath(dir.path);
    final old = await factory.openDatabase(
      p.join(dir.path, 'niyyah_app.db'),
      options: OpenDatabaseOptions(version: 1, onCreate: (db, _) async {}),
    );
    await old.close();

    final db = AppDatabase(factory: factory);
    final tables = await (await db.database).rawQuery(
      "SELECT name FROM sqlite_master WHERE name = 'adhkar_progress'",
    );
    expect(tables, hasLength(1));
    await db.close();
    await dir.delete(recursive: true);
  });

  test('each part of the day suggests its wird', () {
    AdhkarPeriod? at(int h) =>
        AdhkarPeriod.suggestedAt(DateTime(2026, 12, 17, h));
    expect(at(6), AdhkarPeriod.morning);
    expect(at(13), isNull);
    expect(at(16), AdhkarPeriod.evening);
    expect(at(22), AdhkarPeriod.sleep);
    expect(at(2), AdhkarPeriod.sleep);
  });

  test('each wird goes with its intentions', () {
    expect(AdhkarPeriod.morning.intentionCategoryId, dhikrCategoryId);
    expect(AdhkarPeriod.sleep.intentionCategoryId, sleepCategoryId);
    expect(AdhkarPeriod.forCategory(sleepCategoryId), [AdhkarPeriod.sleep]);
    expect(AdhkarPeriod.forCategory(dhikrCategoryId), [
      AdhkarPeriod.morning,
      AdhkarPeriod.evening,
    ]);
    expect(AdhkarPeriod.forCategory('food'), isEmpty);
  });

  test('the sleep reminder is on at bedtime by default', () {
    final r = AdhkarReminder.defaults(AdhkarPeriod.sleep);
    expect((r.enabled, r.hour, r.minute), (true, 22, 30));
  });

  test('the adhkar file is well formed', () {
    final json =
        jsonDecode(File('assets/data/adhkar.json').readAsStringSync())
            as Map<String, dynamic>;
    final ids = <String>{};
    for (final period in AdhkarPeriod.values) {
      final items = json[period.name] as List;
      expect(items, isNotEmpty);
      for (final item in items.cast<Map<String, dynamic>>()) {
        expect(ids.add(item['id'] as String), isTrue, reason: 'duplicate id');
        expect(item['count'] as int, greaterThanOrEqualTo(1));
        expect((item['text'] as String).trim(), isNotEmpty);
        expect((item['source'] as Map)['ar'], isNotEmpty);
      }
    }
  });
}
