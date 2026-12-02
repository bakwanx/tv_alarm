import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../playlist/domain/usecases/get_playlist.dart';
import '../../domain/entities/ringing_session.dart';
import '../../domain/usecases/ringing_usecases.dart';

part 'ringing_state.dart';

/// Mirrors the engine's ringing session and owns the play queue: videos play
/// in playlist order and the playlist loops until the alarm is stopped.
class RingingCubit extends Cubit<RingingState> {
  RingingCubit({
    required WatchRinging watchRinging,
    required GetPlaylist getPlaylist,
    required StopRinging stopRinging,
    required SnoozeRinging snoozeRinging,
  }) : _getPlaylist = getPlaylist,
       _stopRinging = stopRinging,
       _snoozeRinging = snoozeRinging,
       super(const RingingState()) {
    _subscription = watchRinging().listen(_onSession);
  }

  final GetPlaylist _getPlaylist;
  final StopRinging _stopRinging;
  final SnoozeRinging _snoozeRinging;
  late final StreamSubscription<RingingSession?> _subscription;

  Future<void> _onSession(RingingSession? session) async {
    if (session == null) {
      emit(const RingingState());
      return;
    }
    if (session == state.session) return;

    emit(RingingState(session: session, loading: true));
    final playlist = (await _getPlaylist()).valueOrNull ?? const [];
    if (isClosed || state.session != session) return;
    emit(RingingState(session: session, queue: playlist, playCount: 1));
  }

  /// Advances to the next video, looping back to the first one.
  void next() {
    if (state.queue.isEmpty) return;
    emit(
      state.copyWith(
        index: (state.index + 1) % state.queue.length,
        playCount: state.playCount + 1,
      ),
    );
  }

  /// No video could be played (usually no internet right after the TV woke
  /// up); switch to the built-in chime so the alarm still wakes you.
  void playbackUnavailable() {
    if (state.isRinging) emit(state.copyWith(offline: true));
  }

  void stop() => _stopRinging();

  void snooze() => _snoozeRinging();

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
