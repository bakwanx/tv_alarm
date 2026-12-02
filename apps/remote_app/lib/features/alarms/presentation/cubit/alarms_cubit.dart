import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../domain/usecases/alarm_usecases.dart';

enum AlarmsStatus { loading, ready, failure }

class AlarmsState extends Equatable {
  const AlarmsState({
    this.status = AlarmsStatus.loading,
    this.alarms = const [],
    this.failure,
    this.message,
  });

  final AlarmsStatus status;
  final List<Alarm> alarms;

  /// Why loading failed (full-screen error).
  final Failure? failure;

  /// One-off message for a snackbar (e.g. a toggle that failed).
  final String? message;

  AlarmsState copyWith({
    AlarmsStatus? status,
    List<Alarm>? alarms,
    Failure? failure,
    String? message,
  }) => AlarmsState(
    status: status ?? this.status,
    alarms: alarms ?? this.alarms,
    failure: failure,
    message: message,
  );

  @override
  List<Object?> get props => [status, alarms, failure, message];
}

class AlarmsCubit extends Cubit<AlarmsState> {
  AlarmsCubit({
    required GetAlarms getAlarms,
    required SetAlarmEnabled setAlarmEnabled,
    required DeleteAlarm deleteAlarm,
  }) : _getAlarms = getAlarms,
       _setAlarmEnabled = setAlarmEnabled,
       _deleteAlarm = deleteAlarm,
       super(const AlarmsState());

  final GetAlarms _getAlarms;
  final SetAlarmEnabled _setAlarmEnabled;
  final DeleteAlarm _deleteAlarm;

  Future<void> load() async {
    final result = await _getAlarms();
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        emit(AlarmsState(status: AlarmsStatus.ready, alarms: _sorted(value)));
      case Err(:final failure):
        // Keep showing stale data if we have some.
        emit(
          state.alarms.isEmpty
              ? AlarmsState(status: AlarmsStatus.failure, failure: failure)
              : state.copyWith(message: failure.message),
        );
    }
  }

  /// Optimistic toggle; rolls back if the TV rejects it.
  Future<void> setEnabled(Alarm alarm, bool enabled) async {
    final previous = state.alarms;
    _replace(alarm.copyWith(enabled: enabled));
    final result = await _setAlarmEnabled(alarm.copyWith(enabled: enabled));
    if (result case Err(:final failure)) {
      emit(state.copyWith(alarms: previous, message: failure.message));
    }
  }

  Future<void> delete(Alarm alarm) async {
    final previous = state.alarms;
    emit(
      state.copyWith(alarms: previous.where((a) => a.id != alarm.id).toList()),
    );
    final result = await _deleteAlarm(alarm.id);
    if (result case Err(:final failure)) {
      emit(state.copyWith(alarms: previous, message: failure.message));
    }
  }

  void _replace(Alarm alarm) => emit(
    state.copyWith(
      alarms: [for (final a in state.alarms) a.id == alarm.id ? alarm : a],
    ),
  );

  static List<Alarm> _sorted(List<Alarm> alarms) => [
    ...alarms,
  ]..sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
}
