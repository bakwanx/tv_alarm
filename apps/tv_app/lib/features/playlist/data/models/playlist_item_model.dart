import 'package:shared/shared.dart';

/// Maps [PlaylistItem] to and from its `playlist_items` table row.
abstract final class PlaylistItemModel {
  static PlaylistItem fromRow(Map<String, Object?> row) => PlaylistItem(
    id: row['id'] as String,
    videoId: row['video_id'] as String,
    title: row['title'] as String? ?? '',
    author: row['author'] as String? ?? '',
    position: row['position'] as int,
    addedAt: DateTime.fromMillisecondsSinceEpoch(row['added_at'] as int),
  );

  static Map<String, Object?> toRow(PlaylistItem item) => {
    'id': item.id,
    'video_id': item.videoId,
    'title': item.title,
    'author': item.author,
    'position': item.position,
    'added_at': (item.addedAt ?? DateTime.now()).millisecondsSinceEpoch,
  };
}
