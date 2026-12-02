import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/paired_device.dart';

class PairedDeviceLocalDataSource {
  const PairedDeviceLocalDataSource(this._database);

  static const _table = 'paired_devices';

  final AppDatabase _database;

  Database get _db => _database.db;

  Future<List<PairedDevice>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'last_seen_at DESC');
    return rows.map(_fromRow).toList(growable: false);
  }

  Future<PairedDevice?> findByTokenHash(String tokenHash) async {
    final rows = await _db.query(
      _table,
      where: 'token_hash = ?',
      whereArgs: [tokenHash],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  /// Re-pairing the same phone replaces its previous token.
  Future<void> upsert(PairedDevice device, {required String tokenHash}) =>
      _db.insert(_table, {
        'id': device.id,
        'name': device.name,
        'token_hash': tokenHash,
        'paired_at': device.pairedAt.millisecondsSinceEpoch,
        'last_seen_at': device.lastSeenAt.millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> touch(String id, DateTime at) => _db.update(
    _table,
    {'last_seen_at': at.millisecondsSinceEpoch},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<bool> delete(String id) async =>
      await _db.delete(_table, where: 'id = ?', whereArgs: [id]) > 0;

  static PairedDevice _fromRow(Map<String, Object?> row) => PairedDevice(
    id: row['id'] as String,
    name: row['name'] as String,
    pairedAt: DateTime.fromMillisecondsSinceEpoch(row['paired_at'] as int),
    lastSeenAt: DateTime.fromMillisecondsSinceEpoch(row['last_seen_at'] as int),
  );
}
