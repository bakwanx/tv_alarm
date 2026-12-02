import 'package:shared/shared.dart';

abstract interface class PlaylistRepository {
  /// Emits the ordered playlist, then again after every change.
  Stream<List<PlaylistItem>> watchPlaylist();

  Future<Result<List<PlaylistItem>>> getPlaylist();

  /// Appends a video at the end of the playlist.
  Future<Result<PlaylistItem>> addItem({
    required String videoId,
    required String title,
    required String author,
  });

  Future<Result<void>> removeItem(String id);

  /// Reorders the playlist so that it matches [orderedIds] exactly.
  Future<Result<List<PlaylistItem>>> reorder(List<String> orderedIds);
}
