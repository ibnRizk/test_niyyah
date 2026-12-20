import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/error/exceptions.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../adhkar/data/adhkar_data_sources.dart';
import '../../adhkar/domain/adhkar.dart';

/// Totals of one finished day for `POST /stats`, read from what the app
/// already keeps on the phone. Only counts leave the phone: no texts, no
/// times.
class DailyStatsSource {
  DailyStatsSource(this._db, this._prefs, this._adhkar);

  final AppDatabase _db;
  final SharedPreferences _prefs;
  final AdhkarAssetDataSource _adhkar;

  static const _pushKey = 'stats_push_opened';

  /// The salawat counter's own keys (see `SalawatRepositoryImpl`).
  static const _salawatDay = 'salawat_day';
  static const _salawatToday = 'salawat_today';

  /// The counts of [day]; fields with nothing to report are left out.
  Future<Map<String, Object>> collect(DateTime day) async {
    final key = dayKey(day);
    final (:actions, :intentions) = await _journal(day);
    final adhkar = await _wirds(key);
    final salawat = _salawat(key);
    final pushes = _pushes()[key] ?? const [];
    return {
      if (intentions.isNotEmpty) 'intentions': intentions,
      if (adhkar.isNotEmpty) 'adhkar': adhkar,
      if (salawat > 0) 'salawat': salawat,
      if (actions > 0) 'journal': actions,
      if (pushes.isNotEmpty) 'push_opened': pushes,
    };
  }

  /// Notes that the notification [pushId] was opened on [day].
  Future<void> recordPushOpened(int pushId, DateTime day) async {
    final all = _pushes();
    final key = dayKey(day);
    final ids = {...?all[key], pushId}.take(50).toList();
    all[key] = ids;
    // Older days can no longer be reported.
    final oldest = dayKey(DateTime(day.year, day.month, day.day - 8));
    all.removeWhere((k, _) => k.compareTo(oldest) < 0);
    await _prefs.setString(_pushKey, jsonEncode(all));
  }

  /// Drops what was kept only to report [day].
  Future<void> forget(DateTime day) async {
    final all = _pushes();
    if (all.remove(dayKey(day)) == null) return;
    await _prefs.setString(_pushKey, jsonEncode(all));
  }

  /// "نويت" entries, and intentions renewed per action.
  Future<({int actions, Map<String, int> intentions})> _journal(
    DateTime day,
  ) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final rows = await _query(
      (db) => db.query(
        AppDatabase.journal,
        columns: ['category_id', 'intention_ids'],
        where: 'created_at >= ? AND created_at < ?',
        whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      ),
    );
    final intentions = <String, int>{};
    for (final row in rows) {
      final category = row['category_id'] as String;
      final ids = (row['intention_ids'] as String? ?? '')
          .split(',')
          .where((id) => id.isNotEmpty)
          .length;
      if (ids == 0) continue;
      intentions[category] = ((intentions[category] ?? 0) + ids).clamp(0, 1000);
    }
    return (actions: rows.length.clamp(0, 1000), intentions: intentions);
  }

  /// `1` for each wird finished on [day].
  Future<Map<String, int>> _wirds(String day) async {
    final rows = await _query(
      (db) => db.query(
        AppDatabase.adhkarProgress,
        columns: ['period', 'dhikr_id', 'count'],
        where: 'day = ?',
        whereArgs: [day],
      ),
    );
    final done = <String, int>{};
    for (final period in AdhkarPeriod.values) {
      final counts = {
        for (final r in rows)
          if (r['period'] == period.name)
            r['dhikr_id'] as String: r['count'] as int,
      };
      if (counts.isEmpty) continue;
      final adhkar = await _adhkar.load(period);
      if (WirdProgress(period: period, counts: counts).isComplete(adhkar)) {
        done[period.name] = 1;
      }
    }
    return done;
  }

  /// The counter keeps only its last day: it is known until the next day's
  /// first salawat.
  int _salawat(String day) {
    if (_prefs.getString(_salawatDay) != day) return 0;
    return (_prefs.getInt(_salawatToday) ?? 0).clamp(0, 100000);
  }

  Map<String, List<int>> _pushes() {
    final raw = _prefs.getString(_pushKey);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as List).whereType<int>().toList()),
      );
    } catch (_) {
      return {};
    }
  }

  Future<List<Map<String, Object?>>> _query(
    Future<List<Map<String, Object?>>> Function(Database db) body,
  ) async {
    try {
      return await body(await _db.database);
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  }
}
