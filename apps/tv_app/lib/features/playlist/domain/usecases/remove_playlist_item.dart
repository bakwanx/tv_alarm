import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/playlist_repository.dart';

class RemovePlaylistItem implements UseCase<void, String> {
  const RemovePlaylistItem(this._repository);

  final PlaylistRepository _repository;

  @override
  Future<Result<void>> call(String id) => _repository.removeItem(id);
}
