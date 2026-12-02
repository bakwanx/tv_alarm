import 'package:equatable/equatable.dart';
import 'package:shared/shared.dart';

/// What we know about a YouTube video before adding it.
class VideoPreview extends Equatable {
  const VideoPreview({
    required this.videoId,
    required this.title,
    required this.author,
  });

  final String videoId;
  final String title;
  final String author;

  String get thumbnailUrl => YoutubeLink.thumbnailUrl(videoId);

  @override
  List<Object?> get props => [videoId, title, author];
}
