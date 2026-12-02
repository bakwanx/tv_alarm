import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../playlist/domain/repositories/playlist_repository.dart';
import '../services/alarm_engine.dart';

class GetTvStatus implements UseCase<TvStatus, NoParams> {
  const GetTvStatus(this._engine, this._playlistRepository);

  final AlarmEngine _engine;
  final PlaylistRepository _playlistRepository;

  @override
  Future<Result<TvStatus>> call([NoParams params = const NoParams()]) async {
    final playlist = await _playlistRepository.getPlaylist();
    final ringing = _engine.ringing;
    return Result.ok(
      TvStatus(
        isRinging: ringing != null,
        ringingLabel: ringing?.title,
        upcoming: _engine.upcoming,
        playlistLength: playlist.valueOrNull?.length ?? 0,
        serverTime: DateTime.now(),
      ),
    );
  }
}
