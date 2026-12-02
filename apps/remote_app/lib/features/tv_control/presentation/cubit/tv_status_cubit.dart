import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../domain/usecases/tv_control_usecases.dart';

class TvStatusState extends Equatable {
  const TvStatusState({
    this.status,
    this.online = true,
    this.loaded = false,
    this.message,
  });

  final TvStatus? status;
  final bool online;
  final bool loaded;

  /// One-off feedback for snackbars.
  final String? message;

  bool get isRinging => status?.isRinging ?? false;

  @override
  List<Object?> get props => [status, online, loaded, message];
}

/// Polls the TV while the app is in the foreground, faster while ringing.
class TvStatusCubit extends Cubit<TvStatusState> {
  TvStatusCubit({
    required GetTvStatus getTvStatus,
    required TestAlarm testAlarm,
    required StopRinging stopRinging,
    required SnoozeRinging snoozeRinging,
  }) : _getTvStatus = getTvStatus,
       _testAlarm = testAlarm,
       _stopRinging = stopRinging,
       _snoozeRinging = snoozeRinging,
       super(const TvStatusState()) {
    _lifecycle = AppLifecycleListener(
      onResume: () => _schedule(Duration.zero),
      onPause: () => _timer?.cancel(),
    );
  }

  static const _idleInterval = Duration(seconds: 15);
  static const _ringingInterval = Duration(seconds: 3);

  final GetTvStatus _getTvStatus;
  final TestAlarm _testAlarm;
  final StopRinging _stopRinging;
  final SnoozeRinging _snoozeRinging;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  void start() => _schedule(Duration.zero);

  Future<void> refresh() async {
    final result = await _getTvStatus();
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        emit(TvStatusState(status: value, loaded: true));
      case Err():
        emit(TvStatusState(status: state.status, online: false, loaded: true));
    }
  }

  Future<void> testAlarm() =>
      _run(_testAlarm(), 'Playing your playlist on the TV');

  /// Rings in 2 minutes; the user turns the TV off meanwhile.
  Future<void> wakeTest() => _run(
    _testAlarm(const Duration(minutes: 2)),
    'Test set for 2 minutes from now. Turn the TV off with its remote.',
  );

  Future<void> stop() => _run(_stopRinging(), 'Alarm stopped');

  Future<void> snooze() => _run(_snoozeRinging(), 'Snoozed for 10 minutes');

  Future<void> _run(Future<Result<Object?>> action, String success) async {
    final result = await action;
    if (isClosed) return;
    emit(
      TvStatusState(
        status: state.status,
        online: state.online,
        loaded: state.loaded,
        message: result.isOk ? success : result.failureOrNull!.message,
      ),
    );
    await refresh();
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, () async {
      await refresh();
      if (!isClosed) {
        _schedule(state.isRinging ? _ringingInterval : _idleInterval);
      }
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _lifecycle.dispose();
    return super.close();
  }
}
