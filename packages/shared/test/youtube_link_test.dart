import 'package:shared/shared.dart';
import 'package:test/test.dart';

void main() {
  const id = 'dQw4w9WgXcQ';

  final valid = {
    id,
    'https://www.youtube.com/watch?v=$id',
    'https://youtube.com/watch?v=$id&list=PL123&index=2',
    'https://m.youtube.com/watch?v=$id',
    'https://music.youtube.com/watch?v=$id&feature=share',
    'https://youtu.be/$id',
    'https://youtu.be/$id?si=abcdef',
    'https://www.youtube.com/shorts/$id',
    'https://www.youtube.com/embed/$id',
    'https://www.youtube.com/live/$id',
    'https://www.youtube-nocookie.com/embed/$id',
    'youtube.com/watch?v=$id',
    'Check this out! https://youtu.be/$id?si=xyz',
  };

  for (final input in valid) {
    test('extracts id from "$input"', () {
      expect(YoutubeLink.extractVideoId(input), id);
    });
  }

  final invalid = {
    '',
    'hello world',
    'https://vimeo.com/123456',
    'https://www.youtube.com/playlist?list=PL123',
    'https://www.youtube.com/watch?v=short',
  };

  for (final input in invalid) {
    test('rejects "$input"', () {
      expect(YoutubeLink.extractVideoId(input), isNull);
    });
  }
}
