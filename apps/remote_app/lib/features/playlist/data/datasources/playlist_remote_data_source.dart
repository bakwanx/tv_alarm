import 'package:shared/shared.dart';

import '../../../../core/network/api_client.dart';

class PlaylistRemoteDataSource {
  const PlaylistRemoteDataSource(this._client);

  final ApiClient _client;

  Future<List<PlaylistItem>> getPlaylist() async =>
      _items(await _client.get(ApiRoutes.playlist));

  Future<PlaylistItem> add({
    required String videoId,
    required String title,
    required String author,
  }) async {
    final json = await _client.post(ApiRoutes.playlist, {
      'videoId': videoId,
      'title': title,
      'author': author,
    });
    return PlaylistItem.fromJson((json as Map).cast());
  }

  Future<void> remove(String id) => _client.delete(ApiRoutes.playlistItem(id));

  Future<List<PlaylistItem>> reorder(List<String> ids) async =>
      _items(await _client.put(ApiRoutes.playlistOrder, {'ids': ids}));

  static List<PlaylistItem> _items(Object? json) =>
      ((json as Map)['items'] as List)
          .map((e) => PlaylistItem.fromJson((e as Map).cast()))
          .toList(growable: false);
}
