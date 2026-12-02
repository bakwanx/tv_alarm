import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/playlist_repository.dart';

class AddPlaylistItemParams {
  const AddPlaylistItemParams({
    required this.videoIdOrUrl,
    this.title = '',
    this.author = '',
  });

  final String videoIdOrUrl;
  final String title;
  final String author;
}

class AddPlaylistItem implements UseCase<PlaylistItem, AddPlaylistItemParams> {
  const AddPlaylistItem(this._repository);

  static const maxItems = 200;

  final PlaylistRepository _repository;

  @override
  Future<Result<PlaylistItem>> call(AddPlaylistItemParams params) async {
    final videoId = YoutubeLink.extractVideoId(params.videoIdOrUrl);
    if (videoId == null) {
      return const Result.err(
        ValidationFailure('That does not look like a YouTube video link.'),
      );
    }

    final current = await _repository.getPlaylist();
    if (current case Err(:final failure)) return Result.err(failure);
    final items = current.valueOrNull!;
    if (items.length >= maxItems) {
      return const Result.err(
        ValidationFailure('The playlist is full ($maxItems videos).'),
      );
    }
    if (items.any((item) => item.videoId == videoId)) {
      return const Result.err(
        ValidationFailure('This video is already in the playlist.'),
      );
    }

    final title = params.title.trim();
    return _repository.addItem(
      videoId: videoId,
      title: title.isEmpty ? 'YouTube video' : title,
      author: params.author.trim(),
    );
  }
}
