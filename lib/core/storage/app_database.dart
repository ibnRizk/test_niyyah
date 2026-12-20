import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// The app's single local database.
///
/// Replaces the old `niyyah.db` and `reminders.db`; their data is moved in
/// by `LegacyDataMigration`.
class AppDatabase {
  AppDatabase({this.fileName = 'niyyah_app.db', this.factory});

  final String fileName;

  /// Overridable in tests (sqflite_common_ffi).
  final DatabaseFactory? factory;

  static const _version = 2;

  static const favorites = 'favorites';
  static const journal = 'journal';
  static const reminders = 'reminders';
  static const customIntentions = 'custom_intentions';
  static const adhkarProgress = 'adhkar_progress';

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final f = factory ?? databaseFactory;
    final path = fileName == inMemoryDatabasePath
        ? fileName
        : p.join(await f.getDatabasesPath(), fileName);
    return f.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: _create,
        onUpgrade: _upgrade,
      ),
    );
  }

  Future<void> _create(Database db, int version) async {
    final batch = db.batch()
      ..execute('''
        CREATE TABLE $favorites (
          intention_id TEXT PRIMARY KEY,
          created_at INTEGER NOT NULL
        )''')
      ..execute('''
        CREATE TABLE $journal (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          category_id TEXT NOT NULL,
          intention_ids TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''')
      ..execute('CREATE INDEX idx_journal_created ON $journal (created_at)')
      ..execute('''
        CREATE TABLE $reminders (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          body TEXT NOT NULL,
          hour INTEGER NOT NULL,
          minute INTEGER NOT NULL,
          enabled INTEGER NOT NULL DEFAULT 1,
          category_id TEXT
        )''')
      ..execute('''
        CREATE TABLE $customIntentions (
          id TEXT PRIMARY KEY,
          category_id TEXT NOT NULL,
          title TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''');
    _createAdhkarProgress(batch);
    await batch.commit(noResult: true);
  }

  Future<void> _upgrade(Database db, int from, int to) async {
    final batch = db.batch();
    if (from < 2) _createAdhkarProgress(batch);
    await batch.commit(noResult: true);
  }

  /// Counts per day (`yyyy-MM-dd`), so each day starts from zero.
  static void _createAdhkarProgress(Batch batch) => batch.execute('''
    CREATE TABLE $adhkarProgress (
      day TEXT NOT NULL,
      period TEXT NOT NULL,
      dhikr_id TEXT NOT NULL,
      count INTEGER NOT NULL,
      PRIMARY KEY (day, period, dhikr_id)
    )''');

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
