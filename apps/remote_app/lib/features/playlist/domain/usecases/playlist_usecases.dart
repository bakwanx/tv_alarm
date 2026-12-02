import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/video_preview.dart';
import '../repositories/playlist_repository.dart';

class GetPlaylist implements UseCase<List<PlaylistItem>, NoParams> {
  const GetPlaylist(this._repository);

  final PlaylistRepository _repository;

  @override
  Future<Result<List<PlaylistItem>>> call([
    NoParams params = const NoParams(),
  ]) => _repository.getPlaylist();
}

/// Turns any YouTube link (or shared text) into a [VideoPreview].
class PreviewVideo implements UseCase<VideoPreview, String> {
  const PreviewVideo(this._metadata);

  final VideoMetadataRepository _metadata;

  @override
  Future<Result<VideoPreview>> call(String link) async {
    final videoId = YoutubeLink.extractVideoId(link);
    if (videoId == null) {
      return const Result.err(
        ValidationFailure(
          'Paste a YouTube video link (youtube.com or youtu.be).',
        ),
      );
    }
    final result = await _metadata.lookup(videoId);
    // Metadata is nice-to-have: private/age-gated videos have none.
    return Result.ok(
      result.valueOrNull ??
          VideoPreview(videoId: videoId, title: 'YouTube video', author: ''),
    );
  }
}

class AddVideo implements UseCase<PlaylistItem, VideoPreview> {
  const AddVideo(this._repository);

  final PlaylistRepository _repository;

  @override
  Future<Result<PlaylistItem>> call(VideoPreview video) =>
      _repository.addVideo(video);
}

class RemoveVideo implements UseCase<void, String> {
  const RemoveVideo(this._repository);

  final PlaylistRepository _repository;

  @override
  Future<Result<void>> call(String id) => _repository.removeVideo(id);
}

class ReorderPlaylist implements UseCase<List<PlaylistItem>, List<String>> {
  const ReorderPlaylist(this._repository);

  final PlaylistRepository _repository;

  @override
  Future<Result<List<PlaylistItem>>> call(List<String> orderedIds) =>
      _repository.reorder(orderedIds);
}
