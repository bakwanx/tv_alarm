import 'package:shared/shared.dart';

import '../repositories/playlist_repository.dart';

class WatchPlaylist {
  const WatchPlaylist(this._repository);

  final PlaylistRepository _repository;

  Stream<List<PlaylistItem>> call() => _repository.watchPlaylist();
}
