import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../domain/usecases/alarm_usecases.dart';

enum EditorStatus { editing, saving, saved, deleted }

class AlarmEditorState extends Equatable {
  const AlarmEditorState({
    required this.alarm,
    required this.isNew,
    this.status = EditorStatus.editing,
    this.error,
  });

  final Alarm alarm;
  final bool isNew;
  final EditorStatus status;
  final String? error;

  bool get busy => status == EditorStatus.saving;

  AlarmEditorState copyWith({
    Alarm? alarm,
    EditorStatus? status,
    String? error,
  }) => AlarmEditorState(
    alarm: alarm ?? this.alarm,
    isNew: isNew,
    status: status ?? this.status,
    error: error,
  );

  @override
  List<Object?> get props => [alarm, isNew, status, error];
}

class AlarmEditorCubit extends Cubit<AlarmEditorState> {
  AlarmEditorCubit({
    required SaveAlarm saveAlarm,
    required DeleteAlarm deleteAlarm,
    Alarm? initial,
  }) : _saveAlarm = saveAlarm,
       _deleteAlarm = deleteAlarm,
       super(
         AlarmEditorState(
           alarm: initial ?? _defaultAlarm(),
           isNew: initial == null,
         ),
       );

  final SaveAlarm _saveAlarm;
  final DeleteAlarm _deleteAlarm;

  static Alarm _defaultAlarm() =>
      const Alarm(id: '', hour: 6, minute: 30, days: Weekday.workdays);

  void setTime(int hour, int minute) => emit(
    state.copyWith(
      alarm: state.alarm.copyWith(hour: hour, minute: minute),
    ),
  );

  void toggleDay(Weekday day) {
    final days = {...state.alarm.days};
    if (!days.remove(day)) days.add(day);
    emit(state.copyWith(alarm: state.alarm.copyWith(days: days)));
  }

  void setDays(Set<Weekday> days) =>
      emit(state.copyWith(alarm: state.alarm.copyWith(days: days)));

  void setLabel(String label) =>
      emit(state.copyWith(alarm: state.alarm.copyWith(label: label)));

  Future<void> save() async {
    emit(state.copyWith(status: EditorStatus.saving));
    // Saving re-enables an alarm that was switched off.
    final result = await _saveAlarm(state.alarm.copyWith(enabled: true));
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(alarm: value, status: EditorStatus.saved));
      case Err(:final failure):
        emit(
          state.copyWith(status: EditorStatus.editing, error: failure.message),
        );
    }
  }

  Future<void> delete() async {
    if (state.isNew) return;
    emit(state.copyWith(status: EditorStatus.saving));
    final result = await _deleteAlarm(state.alarm.id);
    switch (result) {
      case Ok():
        emit(state.copyWith(status: EditorStatus.deleted));
      case Err(:final failure):
        emit(
          state.copyWith(status: EditorStatus.editing, error: failure.message),
        );
    }
  }
}
