import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Owns the single SQLite database of the TV app.
///
/// SQLite is used (rather than a key-value store) because the TV is the
/// source of truth for relational, ordered data: alarms, an ordered playlist
/// and paired devices looked up by token hash.
class AppDatabase {
  AppDatabase._(this.db);

  static const _name = 'wakelist_tv.db';
  static const _version = 1;

  final Database db;

  static Future<AppDatabase> open() async {
    final path = p.join(await getDatabasesPath(), _name);
    final db = await openDatabase(
      path,
      version: _version,
      onCreate: (db, version) async {
        final batch = db.batch()
          ..execute('''
            CREATE TABLE alarms (
              id TEXT PRIMARY KEY,
              label TEXT NOT NULL DEFAULT '',
              hour INTEGER NOT NULL,
              minute INTEGER NOT NULL,
              days TEXT NOT NULL DEFAULT '',
              enabled INTEGER NOT NULL DEFAULT 1,
              created_at INTEGER NOT NULL
            )''')
          ..execute('''
            CREATE TABLE playlist_items (
              id TEXT PRIMARY KEY,
              video_id TEXT NOT NULL,
              title TEXT NOT NULL DEFAULT '',
              author TEXT NOT NULL DEFAULT '',
              position INTEGER NOT NULL,
              added_at INTEGER NOT NULL
            )''')
          ..execute('''
            CREATE TABLE paired_devices (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              token_hash TEXT NOT NULL UNIQUE,
              paired_at INTEGER NOT NULL,
              last_seen_at INTEGER NOT NULL
            )''')
          ..execute('''
            CREATE TABLE settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )''');
        await batch.commit(noResult: true);
      },
    );
    return AppDatabase._(db);
  }

  Future<String?> getSetting(String key) async {
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) => db.insert('settings', {
    'key': key,
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}
