import 'package:shared/shared.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../models/alarm_model.dart';

class AlarmLocalDataSource {
  const AlarmLocalDataSource(this._database);

  static const _table = 'alarms';

  final AppDatabase _database;

  Database get _db => _database.db;

  Future<List<Alarm>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'hour, minute, created_at');
    return rows.map(AlarmModel.fromRow).toList(growable: false);
  }

  Future<Alarm?> getById(String id) async {
    final rows = await _db.query(
      _table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : AlarmModel.fromRow(rows.first);
  }

  /// Updates the alarm in place (keeping `created_at`) or inserts it.
  Future<void> upsert(Alarm alarm) async {
    final row = AlarmModel.toRow(alarm);
    final updated = await _db.update(
      _table,
      row,
      where: 'id = ?',
      whereArgs: [alarm.id],
    );
    if (updated == 0) {
      await _db.insert(_table, {
        ...row,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  Future<bool> delete(String id) async =>
      await _db.delete(_table, where: 'id = ?', whereArgs: [id]) > 0;
}
