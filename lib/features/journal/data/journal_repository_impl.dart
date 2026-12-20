import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../../../core/error/api_result.dart';
import '../../../core/error/exceptions.dart';
import '../../../core/storage/app_database.dart';
import '../domain/entities/journal_entry.dart';
import '../domain/journey_calculator.dart';
import '../domain/repositories/journal_repository.dart';

class JournalLocalDataSource {
  JournalLocalDataSource(this._db);
  final AppDatabase _db;

  Future<int> insert(JournalEntry entry) async {
    try {
      final db = await _db.database;
      return db.insert(AppDatabase.journal, {
        'category_id': entry.categoryId,
        'intention_ids': entry.intentionIds.join(','),
        'created_at': entry.createdAt.millisecondsSinceEpoch,
      });
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  }

  /// Entries created at or after [from].
  Future<List<JournalEntry>> since(DateTime from) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        AppDatabase.journal,
        where: 'created_at >= ?',
        whereArgs: [from.millisecondsSinceEpoch],
        orderBy: 'created_at DESC',
      );
      return rows.map(_toEntry).toList();
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  }

  static JournalEntry _toEntry(Map<String, Object?> row) {
    final ids = (row['intention_ids'] as String?) ?? '';
    return JournalEntry(
      id: row['id'] as int?,
      categoryId: row['category_id'] as String,
      intentionIds: ids.isEmpty ? const [] : ids.split(','),
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    );
  }
}

class JournalRepositoryImpl implements JournalRepository {
  JournalRepositoryImpl(this._local, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final JournalLocalDataSource _local;
  final DateTime Function() _clock;
  final _changes = StreamController<void>.broadcast();

  /// How far back the streak is counted.
  static const _lookback = Duration(days: 400);

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<ApiResult<JournalEntry>> log({
    required String categoryId,
    required List<String> intentionIds,
  }) => guard(() async {
    if (intentionIds.isEmpty) {
      throw const CacheException('No intention selected');
    }
    final entry = JournalEntry(
      categoryId: categoryId,
      intentionIds: intentionIds,
      createdAt: _clock(),
    );
    final id = await _local.insert(entry);
    _changes.add(null);
    return JournalEntry(
      id: id,
      categoryId: entry.categoryId,
      intentionIds: entry.intentionIds,
      createdAt: entry.createdAt,
    );
  });

  @override
  Future<ApiResult<JourneyStats>> getStats() => guard(() async {
    final now = _clock();
    final entries = await _local.since(now.subtract(_lookback));
    return JourneyCalculator.compute(entries, now);
  });
}
