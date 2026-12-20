import 'package:sqflite/sqflite.dart';

import '../../../core/error/api_result.dart';
import '../../../core/error/exceptions.dart';
import '../../../core/storage/app_database.dart';
import '../domain/favorites_repository.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  FavoritesRepositoryImpl(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Future<ApiResult<List<String>>> getFavoriteIds() => guard(() async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        AppDatabase.favorites,
        columns: ['intention_id'],
        orderBy: 'created_at DESC',
      );
      return rows.map((r) => r['intention_id'] as String).toList();
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  });

  @override
  Future<ApiResult<bool>> toggle(String intentionId) => guard(() async {
    try {
      final db = await _db.database;
      final removed = await db.delete(
        AppDatabase.favorites,
        where: 'intention_id = ?',
        whereArgs: [intentionId],
      );
      if (removed > 0) return false;
      await db.insert(AppDatabase.favorites, {
        'intention_id': intentionId,
        'created_at': _clock().millisecondsSinceEpoch,
      });
      return true;
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  });
}
