import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/playlist_repository.dart';

class ReorderPlaylist implements UseCase<List<PlaylistItem>, List<String>> {
  const ReorderPlaylist(this._repository);

  final PlaylistRepository _repository;

  @override
  Future<Result<List<PlaylistItem>>> call(List<String> orderedIds) async {
    final current = await _repository.getPlaylist();
    if (current case Err(:final failure)) return Result.err(failure);

    final currentIds = current.valueOrNull!.map((i) => i.id).toSet();
    final requested = orderedIds.toSet();
    if (requested.length != orderedIds.length ||
        requested.length != currentIds.length ||
        !requested.containsAll(currentIds)) {
      return const Result.err(
        ValidationFailure(
          'The playlist changed meanwhile. Refresh and try again.',
        ),
      );
    }
    return _repository.reorder(orderedIds);
  }
}
