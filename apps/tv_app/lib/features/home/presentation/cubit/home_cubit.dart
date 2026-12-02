import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../alarm_engine/domain/usecases/ringing_usecases.dart';
import '../../../alarms/domain/usecases/watch_alarms.dart';
import '../../../pairing/domain/usecases/paired_devices.dart';
import '../../../playlist/domain/usecases/watch_playlist.dart';
import '../../domain/usecases/device_setup_usecases.dart';

class HomeState extends Equatable {
  const HomeState({
    this.alarms = const [],
    this.upcoming,
    this.playlistCount = 0,
    this.pairedCount = 0,
    this.canWakeFromBackground = true,
  });

  final List<Alarm> alarms;
  final UpcomingAlarm? upcoming;
  final int playlistCount;
  final int pairedCount;
  final bool canWakeFromBackground;

  HomeState copyWith({
    List<Alarm>? alarms,
    UpcomingAlarm? Function()? upcoming,
    int? playlistCount,
    int? pairedCount,
    bool? canWakeFromBackground,
  }) => HomeState(
    alarms: alarms ?? this.alarms,
    upcoming: upcoming == null ? this.upcoming : upcoming(),
    playlistCount: playlistCount ?? this.playlistCount,
    pairedCount: pairedCount ?? this.pairedCount,
    canWakeFromBackground: canWakeFromBackground ?? this.canWakeFromBackground,
  );

  @override
  List<Object?> get props => [
    alarms,
    upcoming,
    playlistCount,
    pairedCount,
    canWakeFromBackground,
  ];
}

/// Everything the ambient home screen shows, kept live while the phone
/// edits alarms and the playlist.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required WatchAlarms watchAlarms,
    required WatchUpcomingAlarm watchUpcomingAlarm,
    required WatchPlaylist watchPlaylist,
    required WatchPairedDevices watchPairedDevices,
    required CheckWakePermission checkWakePermission,
    required TriggerTestAlarm triggerTestAlarm,
  }) : _checkWakePermission = checkWakePermission,
       _triggerTestAlarm = triggerTestAlarm,
       super(const HomeState()) {
    _subscriptions.addAll([
      watchAlarms().listen((alarms) => emit(state.copyWith(alarms: alarms))),
      watchUpcomingAlarm().listen(
        (upcoming) => emit(state.copyWith(upcoming: () => upcoming)),
      ),
      watchPlaylist().listen(
        (items) => emit(state.copyWith(playlistCount: items.length)),
      ),
      watchPairedDevices().listen(
        (devices) => emit(state.copyWith(pairedCount: devices.length)),
      ),
    ]);
    refreshPermissions();
  }

  final CheckWakePermission _checkWakePermission;
  final TriggerTestAlarm _triggerTestAlarm;
  final _subscriptions = <StreamSubscription<Object?>>[];

  Future<void> refreshPermissions() async {
    final granted = await _checkWakePermission();
    if (!isClosed) emit(state.copyWith(canWakeFromBackground: granted));
  }

  void testAlarm() => _triggerTestAlarm();

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
