import 'package:shared/shared.dart';

import '../entities/video_preview.dart';

abstract interface class PlaylistRepository {
  Future<Result<List<PlaylistItem>>> getPlaylist();

  Future<Result<PlaylistItem>> addVideo(VideoPreview video);

  Future<Result<void>> removeVideo(String id);

  Future<Result<List<PlaylistItem>>> reorder(List<String> orderedIds);
}

abstract interface class VideoMetadataRepository {
  /// Title and channel of a public YouTube video.
  Future<Result<VideoPreview>> lookup(String videoId);
}
