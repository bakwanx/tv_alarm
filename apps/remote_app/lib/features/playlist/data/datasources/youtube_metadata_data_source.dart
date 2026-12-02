import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/shared.dart';

import '../../domain/entities/video_preview.dart';

/// Uses YouTube's public oEmbed endpoint (no API key needed).
class YoutubeMetadataDataSource {
  const YoutubeMetadataDataSource(this._http);

  final http.Client _http;

  Future<VideoPreview> lookup(String videoId) async {
    final response = await _http
        .get(YoutubeLink.oEmbedUri(videoId))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw http.ClientException('oEmbed ${response.statusCode}');
    }
    final json = (jsonDecode(utf8.decode(response.bodyBytes)) as Map)
        .cast<String, Object?>();
    return VideoPreview(
      videoId: videoId,
      title: json['title'] as String? ?? 'YouTube video',
      author: json['author_name'] as String? ?? '',
    );
  }
}
