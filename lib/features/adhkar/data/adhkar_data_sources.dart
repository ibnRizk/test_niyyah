import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/error/exceptions.dart';
import '../../../core/network/cached_endpoint.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/utils/log.dart';
import '../../intentions/domain/entities/intention.dart';
import '../domain/adhkar.dart';

/// The adhkar: the server's copy when the app has one, else
/// `assets/data/adhkar.json`. Read once until [reset].
class AdhkarAssetDataSource {
  AdhkarAssetDataSource({AssetBundle? bundle, CachedEndpoint? remote})
    : _bundle = bundle ?? rootBundle,
      _remote = remote;

  static const path = 'assets/data/adhkar.json';
  final AssetBundle _bundle;
  final CachedEndpoint? _remote;
  Map<AdhkarPeriod, List<Dhikr>>? _cache;
  final _changes = StreamController<void>.broadcast();

  /// Emits when newer content replaced what was read.
  Stream<void> get changes => _changes.stream;

  Future<List<Dhikr>> load(AdhkarPeriod period) async {
    final cache = _cache ??= _fromServer() ?? await _read();
    return cache[period] ?? const [];
  }

  /// Forgets what was read, so the next [load] sees new server content.
  void reset() {
    _cache = null;
    _changes.add(null);
  }

  /// The adhkar in a `GET /content` body; throws if it is malformed.
  static Map<AdhkarPeriod, List<Dhikr>> parseContent(
    Map<String, dynamic> content,
  ) => parse(content['adhkar'] as Map<String, dynamic>);

  /// Every period of [json] (the shape of the bundled file).
  static Map<AdhkarPeriod, List<Dhikr>> parse(Map<String, dynamic> json) => {
    for (final period in AdhkarPeriod.values)
      period: [
        for (final item in (json[period.name] as List? ?? const []))
          _dhikr(item as Map<String, dynamic>),
      ],
  };

  Map<AdhkarPeriod, List<Dhikr>>? _fromServer() {
    final body = _remote?.cached;
    if (body == null) return null;
    try {
      return parseContent(body);
    } catch (e) {
      Log.w('Server adhkar unreadable, using the bundled ones: $e');
      return null;
    }
  }

  Future<Map<AdhkarPeriod, List<Dhikr>>> _read() async {
    try {
      return parse(
        jsonDecode(await _bundle.loadString(path)) as Map<String, dynamic>,
      );
    } catch (e) {
      throw CacheException('Adhkar could not be read: $e');
    }
  }

  static Dhikr _dhikr(Map<String, dynamic> j) {
    final count = j['count'] as int? ?? 1;
    return Dhikr(
      id: j['id'] as String,
      text: j['text'] as String,
      count: count < 1 ? 1 : count,
      source: _text(j['source']) ?? const LocalizedText.same(''),
      virtue: _text(j['virtue']),
      isQuran: j['quran'] as bool? ?? false,
    );
  }

  static LocalizedText? _text(Object? v) => v is Map<String, dynamic>
      ? LocalizedText(
          ar: v['ar'] as String? ?? '',
          en: v['en'] as String? ?? '',
        )
      : null;
}

/// Today's counts, in [AppDatabase.adhkarProgress].
class AdhkarProgressDataSource {
  AdhkarProgressDataSource(this._db);
  final AppDatabase _db;

  Future<Map<String, int>> counts(String day, AdhkarPeriod period) => _run((
    db,
  ) async {
    final rows = await db.query(
      AppDatabase.adhkarProgress,
      columns: ['dhikr_id', 'count'],
      where: 'day = ? AND period = ?',
      whereArgs: [day, period.name],
    );
    return {for (final r in rows) r['dhikr_id'] as String: r['count'] as int};
  });

  Future<void> save(String day, AdhkarPeriod period, String id, int count) =>
      _run(
        (db) => db.insert(AppDatabase.adhkarProgress, {
          'day': day,
          'period': period.name,
          'dhikr_id': id,
          'count': count,
        }, conflictAlgorithm: ConflictAlgorithm.replace),
      );

  Future<void> clear(String day, AdhkarPeriod period) => _run(
    (db) => db.delete(
      AppDatabase.adhkarProgress,
      where: 'day = ? AND period = ?',
      whereArgs: [day, period.name],
    ),
  );

  Future<T> _run<T>(Future<T> Function(Database db) body) async {
    try {
      return await body(await _db.database);
    } on DatabaseException catch (e) {
      throw CacheException(e.toString());
    }
  }
}

/// Reminder settings, one preference per wird.
class AdhkarReminderStore {
  AdhkarReminderStore(
    this._prefs, {
    AdhkarReminder Function(AdhkarPeriod)? defaults,
  }) : _defaults = defaults ?? AdhkarReminder.defaults;
  final SharedPreferences _prefs;

  /// The settings of a wird the user never changed.
  final AdhkarReminder Function(AdhkarPeriod) _defaults;

  static String _key(AdhkarPeriod p) => 'adhkar_reminder_${p.name}';

  AdhkarReminder read(AdhkarPeriod period) {
    final raw = _prefs.getString(_key(period));
    final fallback = _defaults(period);
    if (raw == null) return fallback;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      // A time the user never picked follows the current default.
      final ownTime = _ownTime(j);
      return AdhkarReminder(
        period: period,
        enabled: j['enabled'] as bool? ?? fallback.enabled,
        hour: ownTime
            ? ((j['hour'] as int?) ?? fallback.hour).clamp(0, 23)
            : fallback.hour,
        minute: ownTime
            ? ((j['minute'] as int?) ?? fallback.minute).clamp(0, 59)
            : fallback.minute,
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
      );
    } catch (_) {
      return fallback;
    }
  }

  /// Settings saved before `own_time` existed keep their time.
  static bool _ownTime(Map<String, dynamic> j) =>
      j['own_time'] as bool? ?? true;

  bool _storedOwnTime(AdhkarPeriod period) {
    final raw = _prefs.getString(_key(period));
    if (raw == null) return false;
    try {
      return _ownTime(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return false;
    }
  }

  static const _permissionKey = 'adhkar_permission_asked';

  bool get permissionAsked => _prefs.getBool(_permissionKey) ?? false;

  Future<void> markPermissionAsked() => _prefs.setBool(_permissionKey, true);

  static String _intendedKey(AdhkarPeriod p) => 'adhkar_intended_${p.name}';

  /// The last day (`yyyy-MM-dd`) the user intended before [period]'s wird.
  String? intendedDay(AdhkarPeriod period) =>
      _prefs.getString(_intendedKey(period));

  Future<void> saveIntendedDay(AdhkarPeriod period, String day) async {
    final ok = await _prefs.setString(_intendedKey(period), day);
    if (!ok) throw const CacheException('Intention not saved');
  }

  /// Saves [r]. [byUser] marks its time as the user's own choice; without it
  /// the time keeps following the default, unless the user picked it before.
  Future<void> write(AdhkarReminder r, {bool byUser = false}) async {
    final ownTime = byUser || _storedOwnTime(r.period);
    final ok = await _prefs.setString(
      _key(r.period),
      jsonEncode({
        'enabled': r.enabled,
        'hour': r.hour,
        'minute': r.minute,
        'own_time': ownTime,
        'title': r.title,
        'body': r.body,
      }),
    );
    if (!ok) throw const CacheException('Reminder settings not saved');
  }
}
