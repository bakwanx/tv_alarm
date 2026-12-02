import 'package:equatable/equatable.dart';

import '../utils/youtube_link.dart';

/// One YouTube video in the alarm playlist. Videos play ordered by
/// [position] (ascending) when an alarm rings.
class PlaylistItem extends Equatable {
  const PlaylistItem({
    required this.id,
    required this.videoId,
    required this.title,
    required this.position,
    this.author = '',
    this.addedAt,
  });

  final String id;
  final String videoId;
  final String title;
  final String author;
  final int position;
  final DateTime? addedAt;

  String get thumbnailUrl => YoutubeLink.thumbnailUrl(videoId);
  String get watchUrl => YoutubeLink.watchUrl(videoId);

  PlaylistItem copyWith({int? position, String? title, String? author}) {
    return PlaylistItem(
      id: id,
      videoId: videoId,
      title: title ?? this.title,
      author: author ?? this.author,
      position: position ?? this.position,
      addedAt: addedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'videoId': videoId,
    'title': title,
    'author': author,
    'position': position,
    'addedAt': addedAt?.millisecondsSinceEpoch,
  };

  factory PlaylistItem.fromJson(Map<String, Object?> json) {
    final addedAt = json['addedAt'] as num?;
    return PlaylistItem(
      id: json['id'] as String,
      videoId: json['videoId'] as String,
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      position: (json['position'] as num?)?.toInt() ?? 0,
      addedAt: addedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(addedAt.toInt()),
    );
  }

  @override
  List<Object?> get props => [id, videoId, title, author, position, addedAt];
}
