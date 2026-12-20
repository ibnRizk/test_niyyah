import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/cached_endpoint.dart';
import '../../../../core/storage/app_database.dart';
import '../../../../core/utils/log.dart';
import '../../domain/entities/intention.dart';
import '../models/intention_models.dart';

/// The intentions library: the server's copy when the app has one, else
/// the one bundled with the app.
class IntentionsAssetDataSource {
  IntentionsAssetDataSource({AssetBundle? bundle, CachedEndpoint? remote})
    : _bundle = bundle ?? rootBundle,
      _remote = remote;

  static const path = 'assets/data/intentions.json';

  final AssetBundle _bundle;
  final CachedEndpoint? _remote;
  List<IntentionCategory>? _cache;
  final _changes = StreamController<void>.broadcast();

  /// Emits when newer content replaced what was read.
  Stream<void> get changes => _changes.stream;

  /// The library in a `GET /content` body; throws if it is malformed.
  static List<IntentionCategory> parseContent(Map<String, dynamic> content) =>
      IntentionJson.categories(content['intentions'] as Map<String, dynamic>);

  Future<List<IntentionCategory>> load() async {
    if (_cache != null) return _cache!;
    final remote = _fromServer();
    if (remote != null) return _cache = remote;
    try {
      final raw = await _bundle.loadString(path);
      return _cache = IntentionJson.categories(
        json.decode(raw) as Map<String, dynamic>,
      );
    } catch (e) {
      throw CacheException('Could not read the intentions library: $e');
    }
  }

  /// Forgets what was read, so the next [load] sees new server content.
  void reset() {
    _cache = null;
    _changes.add(null);
  }

  List<IntentionCategory>? _fromServer() {
    final body = _remote?.cached;
    if (body == null) return null;
    try {
      return parseContent(body);
    } catch (e) {
      Log.w('Server intentions unreadable, using the bundled ones: $e');
      return null;
    }
  }
}

/// Intentions the user wrote.
class CustomIntentionsDataSource {
  CustomIntentionsDataSource(this._db);

  final AppDatabase _db;

  Future<List<Intention>> getAll() async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        AppDatabase.customIntentions,
        orderBy: 'created_at DESC',
      );
      return rows.map(CustomIntentionRow.toEntity).toList();
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  }

  Future<void> insert(Intention intention, DateTime at) async {
    try {
      final db = await _db.database;
      await db.insert(
        AppDatabase.customIntentions,
        CustomIntentionRow.fromEntity(intention, at),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  }

  Future<void> delete(String id) async {
    try {
      final db = await _db.database;
      await db.delete(
        AppDatabase.customIntentions,
        where: 'id = ?',
        whereArgs: [id],
      );
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  }
}
