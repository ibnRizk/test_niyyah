import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../utils/log.dart';
import 'app_database.dart';

/// Moves data from the first version of the app into [AppDatabase], once.
///
/// The old app kept favorites in `niyyah.db` (its path was built without a
/// separator, so on Android the file sits next to the databases folder),
/// reminders in `reminders.db`, and settings under other preference keys.
/// The old files are left in place; nothing is deleted.
class LegacyDataMigration {
  LegacyDataMigration(
    this._db,
    this._prefs, {
    DatabaseFactory? factory,
    Future<void> Function()? cancelOldNotifications,
    DateTime Function()? clock,
  }) : _factory = factory ?? databaseFactory,
       _cancelOldNotifications = cancelOldNotifications,
       _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final SharedPreferences _prefs;
  final DatabaseFactory _factory;
  final Future<void> Function()? _cancelOldNotifications;
  final DateTime Function() _clock;

  static const doneKey = 'legacy_migrated_v1';

  /// Old hard-coded intention ids → ids in `assets/data/intentions.json`.
  static const intentionIds = {
    'intention_work_1': 'work_sincerity',
    'intention_work_2': 'work_excellence',
    'intention_study_1': 'study_path',
    'intention_study_2': 'study_increase',
    'intention_sleep_1': 'sleep_wudu',
    'intention_sleep_2': 'sleep_reward',
    'intention_health_1': 'sport_health',
    'intention_health_2': 'sport_strength',
    'intention_worship_1': 'prayer_khushu',
    'intention_worship_2': 'prayer_on_time',
  };

  Future<void> run() async {
    if (_prefs.getBool(doneKey) ?? false) return;
    try {
      await _migratePreferences();
      final dir = await _factory.getDatabasesPath();
      await _migrateFavorites(['${dir}niyyah.db', p.join(dir, 'niyyah.db')]);
      final moved = await _migrateReminders(p.join(dir, 'reminders.db'));
      // Old reminders were scheduled under other notification ids; drop them
      // so the moved ones are not shown twice once they are rescheduled.
      if (moved > 0) await _cancelOldNotifications?.call();
      await _prefs.setBool(doneKey, true);
    } catch (e) {
      // Leave the flag unset so the next launch tries again.
      Log.w('Legacy migration failed: $e');
    }
  }

  Future<void> _migratePreferences() async {
    if (!_prefs.containsKey('onboarding_done') &&
        (_prefs.getBool('onboardingCompleted') ?? false)) {
      await _prefs.setBool('onboarding_done', true);
    }
    final lang = _prefs.getString('languageCode');
    if (!_prefs.containsKey('language_code') &&
        (lang == 'ar' || lang == 'en')) {
      await _prefs.setString('language_code', lang!);
    }
    final theme = _prefs.getString('appTheme');
    if (!_prefs.containsKey('theme_mode') &&
        (theme == 'light' || theme == 'dark')) {
      await _prefs.setString('theme_mode', theme!);
    }
  }

  Future<void> _migrateFavorites(List<String> candidates) async {
    final ids = <String>{};
    for (final path in candidates.toSet()) {
      if (!File(path).existsSync()) continue;
      final rows = await _readTable(path, 'favorites', ['intention_id']);
      for (final row in rows) {
        final mapped = intentionIds[row['intention_id']];
        if (mapped != null) ids.add(mapped);
      }
    }
    if (ids.isEmpty) return;
    final db = await _db.database;
    final now = _clock().millisecondsSinceEpoch;
    final batch = db.batch();
    for (final id in ids) {
      batch.insert(AppDatabase.favorites, {
        'intention_id': id,
        'created_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  /// Returns how many reminders were moved.
  Future<int> _migrateReminders(String path) async {
    if (!File(path).existsSync()) return 0;
    final rows = await _readTable(path, 'reminders', [
      'id',
      'title',
      'description',
      'time_hour',
      'time_minute',
      'is_enabled',
    ]);
    if (rows.isEmpty) return 0;
    final db = await _db.database;
    final batch = db.batch();
    for (final row in rows) {
      final hour = row['time_hour'];
      final minute = row['time_minute'];
      if (hour is! int || minute is! int) continue;
      batch.insert(AppDatabase.reminders, {
        'id': 'legacy_${row['id']}',
        'title': (row['title'] as String?)?.trim() ?? '',
        'body': (row['description'] as String?)?.trim() ?? '',
        'hour': hour.clamp(0, 23),
        'minute': minute.clamp(0, 59),
        'enabled': row['is_enabled'] == 0 ? 0 : 1,
        'category_id': null,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
    return rows.length;
  }

  Future<List<Map<String, Object?>>> _readTable(
    String path,
    String table,
    List<String> columns,
  ) async {
    final old = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    try {
      final exists = await old.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [table],
      );
      if (exists.isEmpty) return const [];
      return await old.query(table, columns: columns);
    } finally {
      await old.close();
    }
  }
}
