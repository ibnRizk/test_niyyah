import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/storage/app_database.dart';
import 'package:niyyah/core/storage/legacy_data_migration.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  late Directory dir;
  late AppDatabase db;
  late SharedPreferences prefs;
  var cancelled = 0;

  LegacyDataMigration migration() => LegacyDataMigration(
    db,
    prefs,
    factory: factory,
    cancelOldNotifications: () async => cancelled++,
    clock: () => DateTime(2026, 12, 17),
  );

  Future<void> writeOldFavorites(String path, List<String> ids) async {
    final old = await factory.openDatabase(path);
    await old.execute(
      'CREATE TABLE favorites (id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'intention_id TEXT UNIQUE, title TEXT, description TEXT, verse TEXT, '
      'category TEXT, created_at INTEGER)',
    );
    for (final id in ids) {
      await old.insert('favorites', {'intention_id': id, 'created_at': 1});
    }
    await old.close();
  }

  Future<void> writeOldReminders(List<Map<String, Object?>> rows) async {
    final old = await factory.openDatabase(p.join(dir.path, 'reminders.db'));
    await old.execute(
      'CREATE TABLE reminders (id TEXT PRIMARY KEY, title TEXT NOT NULL, '
      'description TEXT NOT NULL, time_hour INTEGER NOT NULL, '
      'time_minute INTEGER NOT NULL, is_enabled INTEGER NOT NULL DEFAULT 1)',
    );
    for (final r in rows) {
      await old.insert('reminders', r);
    }
    await old.close();
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('niyyah_db');
    await factory.setDatabasesPath(dir.path);
    db = AppDatabase(factory: factory);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    cancelled = 0;
  });

  tearDown(() async {
    await db.close();
    final sibling = File('${dir.path}niyyah.db');
    if (sibling.existsSync()) sibling.deleteSync();
    await dir.delete(recursive: true);
  });

  test('moves old favorites, mapping their ids', () async {
    // The old app built this path without a separator.
    await writeOldFavorites('${dir.path}niyyah.db', [
      'intention_work_1',
      'intention_sleep_1',
      'unknown_id',
    ]);

    await migration().run();

    final rows = await (await db.database).query(AppDatabase.favorites);
    expect(rows.map((r) => r['intention_id']).toSet(), {
      'work_sincerity',
      'sleep_wudu',
    });
  });

  test('moves old reminders and cancels the old notifications', () async {
    await writeOldReminders([
      {
        'id': '1',
        'title': 'الفجر',
        'description': 'جدد نيتك',
        'time_hour': 5,
        'time_minute': 15,
        'is_enabled': 0,
      },
    ]);

    await migration().run();

    final rows = await (await db.database).query(AppDatabase.reminders);
    expect(rows.single['id'], 'legacy_1');
    expect(rows.single['title'], 'الفجر');
    expect(rows.single['hour'], 5);
    expect(rows.single['minute'], 15);
    expect(rows.single['enabled'], 0);
    expect(cancelled, 1);
  });

  test('copies old settings without overwriting new ones', () async {
    SharedPreferences.setMockInitialValues({
      'onboardingCompleted': true,
      'languageCode': 'en',
      'appTheme': 'dark',
      'theme_mode': 'light',
    });
    prefs = await SharedPreferences.getInstance();

    await migration().run();

    expect(prefs.getBool('onboarding_done'), isTrue);
    expect(prefs.getString('language_code'), 'en');
    expect(prefs.getString('theme_mode'), 'light');
  });

  test('runs only once', () async {
    await migration().run();
    await writeOldFavorites('${dir.path}niyyah.db', ['intention_work_1']);

    await migration().run();

    expect(await (await db.database).query(AppDatabase.favorites), isEmpty);
    expect(prefs.getBool(LegacyDataMigration.doneKey), isTrue);
  });

  test('does nothing for a fresh install', () async {
    await migration().run();
    expect(cancelled, 0);
    expect(await (await db.database).query(AppDatabase.reminders), isEmpty);
  });
}
