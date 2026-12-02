import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/playlist_repository.dart';

class GetPlaylist implements UseCase<List<PlaylistItem>, NoParams> {
  const GetPlaylist(this._repository);

  final PlaylistRepository _repository;

  @override
  Future<Result<List<PlaylistItem>>> call([
    NoParams params = const NoParams(),
  ]) => _repository.getPlaylist();
}
