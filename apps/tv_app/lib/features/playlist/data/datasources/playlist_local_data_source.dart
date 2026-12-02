import 'package:shared/shared.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../models/playlist_item_model.dart';

class PlaylistLocalDataSource {
  const PlaylistLocalDataSource(this._database);

  static const _table = 'playlist_items';

  final AppDatabase _database;

  Database get _db => _database.db;

  Future<List<PlaylistItem>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'position, added_at');
    return rows.map(PlaylistItemModel.fromRow).toList(growable: false);
  }

  Future<PlaylistItem> append({
    required String videoId,
    required String title,
    required String author,
  }) async {
    return _db.transaction((txn) async {
      final result = await txn.rawQuery(
        'SELECT COALESCE(MAX(position), -1) + 1 AS next FROM $_table',
      );
      final item = PlaylistItem(
        id: IdGenerator.generate(),
        videoId: videoId,
        title: title,
        author: author,
        position: result.first['next'] as int,
        addedAt: DateTime.now(),
      );
      await txn.insert(_table, PlaylistItemModel.toRow(item));
      return item;
    });
  }

  /// Deletes the item and closes the gap in positions.
  Future<bool> delete(String id) async {
    return _db.transaction((txn) async {
      final deleted = await txn.delete(
        _table,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deleted == 0) return false;
      final rows = await txn.query(
        _table,
        columns: ['id'],
        orderBy: 'position',
      );
      await _writePositions(txn, rows.map((r) => r['id'] as String).toList());
      return true;
    });
  }

  Future<void> reorder(List<String> orderedIds) =>
      _db.transaction((txn) => _writePositions(txn, orderedIds));

  Future<void> _writePositions(Transaction txn, List<String> ids) async {
    final batch = txn.batch();
    for (var i = 0; i < ids.length; i++) {
      batch.update(
        _table,
        {'position': i},
        where: 'id = ?',
        whereArgs: [ids[i]],
      );
    }
    await batch.commit(noResult: true);
  }
}
