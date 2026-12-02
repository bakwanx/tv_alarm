import 'package:shared/shared.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/video_preview.dart';
import '../../domain/repositories/playlist_repository.dart';
import '../datasources/playlist_remote_data_source.dart';
import '../datasources/youtube_metadata_data_source.dart';

class PlaylistRepositoryImpl implements PlaylistRepository {
  const PlaylistRepositoryImpl(this._remote);

  final PlaylistRemoteDataSource _remote;

  @override
  Future<Result<List<PlaylistItem>>> getPlaylist() =>
      guard(_remote.getPlaylist);

  @override
  Future<Result<PlaylistItem>> addVideo(VideoPreview video) => guard(
    () => _remote.add(
      videoId: video.videoId,
      title: video.title,
      author: video.author,
    ),
  );

  @override
  Future<Result<void>> removeVideo(String id) =>
      guard(() => _remote.remove(id));

  @override
  Future<Result<List<PlaylistItem>>> reorder(List<String> orderedIds) =>
      guard(() => _remote.reorder(orderedIds));
}

class VideoMetadataRepositoryImpl implements VideoMetadataRepository {
  const VideoMetadataRepositoryImpl(this._source);

  final YoutubeMetadataDataSource _source;

  @override
  Future<Result<VideoPreview>> lookup(String videoId) async {
    try {
      return Result.ok(await _source.lookup(videoId));
    } on Object {
      return const Result.err(NotFoundFailure('Video details unavailable.'));
    }
  }
}
