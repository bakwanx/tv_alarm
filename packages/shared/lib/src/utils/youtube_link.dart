/// Parses the many shapes of YouTube links into an 11 character video id.
abstract final class YoutubeLink {
  static final RegExp _videoId = RegExp(r'^[A-Za-z0-9_-]{11}$');
  static final RegExp _firstUrl = RegExp(
    r'(https?://\S+)',
    caseSensitive: false,
  );
  static const Set<String> _pathPrefixes = {
    'shorts',
    'embed',
    'live',
    'v',
    'e',
  };

  static bool isValidVideoId(String value) => _videoId.hasMatch(value);

  /// Accepts a bare id, any youtube.com / youtu.be / music.youtube.com /
  /// shorts / embed URL, or text shared from the YouTube app that contains
  /// such a URL. Returns null when no video id can be found.
  static String? extractVideoId(String input) {
    final text = input.trim();
    if (text.isEmpty) return null;
    if (isValidVideoId(text)) return text;

    final rawUrl =
        _firstUrl.firstMatch(text)?.group(1) ??
        (text.contains(' ') ? null : 'https://$text');
    if (rawUrl == null) return null;

    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return null;

    final host = uri.host.toLowerCase().replaceFirst(
      RegExp(r'^(www\.|m\.|music\.)'),
      '',
    );
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

    String? candidate;
    if (host == 'youtu.be') {
      candidate = segments.isEmpty ? null : segments.first;
    } else if (host == 'youtube.com' || host == 'youtube-nocookie.com') {
      candidate = uri.queryParameters['v'];
      if (candidate == null &&
          segments.length >= 2 &&
          _pathPrefixes.contains(segments.first)) {
        candidate = segments[1];
      }
    }

    return candidate != null && isValidVideoId(candidate) ? candidate : null;
  }

  static String watchUrl(String videoId) =>
      'https://www.youtube.com/watch?v=$videoId';

  static String thumbnailUrl(String videoId) =>
      'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

  /// Public oEmbed endpoint (no API key) for title and channel name.
  static Uri oEmbedUri(String videoId) => Uri.https(
    'www.youtube.com',
    '/oembed',
    {'url': watchUrl(videoId), 'format': 'json'},
  );
}
