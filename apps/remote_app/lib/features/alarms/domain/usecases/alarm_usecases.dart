import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/alarm_repository.dart';

class GetAlarms implements UseCase<List<Alarm>, NoParams> {
  const GetAlarms(this._repository);

  final AlarmRepository _repository;

  @override
  Future<Result<List<Alarm>>> call([NoParams params = const NoParams()]) =>
      _repository.getAlarms();
}

/// Creates the alarm when it has no id yet, otherwise updates it.
class SaveAlarm implements UseCase<Alarm, Alarm> {
  const SaveAlarm(this._repository);

  final AlarmRepository _repository;

  @override
  Future<Result<Alarm>> call(Alarm alarm) {
    final normalized = alarm.copyWith(label: alarm.label.trim());
    final invalid = normalized.copyWith(id: 'draft').validate();
    if (invalid != null) return Future.value(Result.err(invalid));
    return normalized.id.isEmpty
        ? _repository.createAlarm(normalized)
        : _repository.updateAlarm(normalized);
  }
}

class SetAlarmEnabled implements UseCase<Alarm, Alarm> {
  const SetAlarmEnabled(this._repository);

  final AlarmRepository _repository;

  @override
  Future<Result<Alarm>> call(Alarm alarm) => _repository.updateAlarm(alarm);
}

class DeleteAlarm implements UseCase<void, String> {
  const DeleteAlarm(this._repository);

  final AlarmRepository _repository;

  @override
  Future<Result<void>> call(String id) => _repository.deleteAlarm(id);
}
