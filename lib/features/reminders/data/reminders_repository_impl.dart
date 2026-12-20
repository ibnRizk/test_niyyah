import 'package:sqflite/sqflite.dart';

import '../../../core/error/api_result.dart';
import '../../../core/error/exceptions.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/utils/log.dart';
import '../domain/reminder.dart';

class RemindersRepositoryImpl implements RemindersRepository {
  RemindersRepositoryImpl(
    this._db,
    this._scheduler, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final ReminderScheduler _scheduler;
  final DateTime Function() _clock;

  @override
  Future<ApiResult<List<Reminder>>> getAll() => guard(() async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        AppDatabase.reminders,
        orderBy: 'hour ASC, minute ASC',
      );
      return rows.map(_fromRow).toList();
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  });

  @override
  Future<ApiResult<Reminder>> save(Reminder reminder) => guard(() async {
    final saved = reminder.id == null
        ? reminder.copyWith(id: 'r_${_clock().microsecondsSinceEpoch}')
        : reminder;
    try {
      final db = await _db.database;
      await db.insert(
        AppDatabase.reminders,
        _toRow(saved),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
    await _sync(saved);
    return saved;
  });

  @override
  Future<ApiResult<void>> delete(String id) => guard(() async {
    try {
      final db = await _db.database;
      await db.delete(AppDatabase.reminders, where: 'id = ?', whereArgs: [id]);
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
    await _scheduler.cancel(id);
  });

  @override
  Future<bool> ensurePermission() async {
    try {
      return await _scheduler.ensurePermission();
    } catch (e) {
      Log.w('Permission request failed: $e');
      return false;
    }
  }

  @override
  Future<void> rescheduleAll() async {
    final result = await getAll();
    if (result case Success(data: final reminders)) {
      for (final r in reminders) {
        await _sync(r);
      }
    }
  }

  /// A scheduling failure (e.g. permission denied) keeps the saved reminder.
  Future<void> _sync(Reminder r) async {
    try {
      if (r.enabled) {
        await _scheduler.schedule(r);
      } else {
        await _scheduler.cancel(r.id!);
      }
    } catch (e) {
      Log.w('Reminder ${r.id} saved but not scheduled: $e');
    }
  }

  static Reminder _fromRow(Map<String, Object?> row) => Reminder(
    id: row['id'] as String,
    title: row['title'] as String,
    body: row['body'] as String,
    hour: row['hour'] as int,
    minute: row['minute'] as int,
    enabled: (row['enabled'] as int) == 1,
    categoryId: row['category_id'] as String?,
  );

  static Map<String, Object?> _toRow(Reminder r) => {
    'id': r.id,
    'title': r.title,
    'body': r.body,
    'hour': r.hour,
    'minute': r.minute,
    'enabled': r.enabled ? 1 : 0,
    'category_id': r.categoryId,
  };
}
