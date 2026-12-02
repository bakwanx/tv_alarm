import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/alarm_repository.dart';

class UpdateAlarm implements UseCase<Alarm, Alarm> {
  const UpdateAlarm(this._repository);

  final AlarmRepository _repository;

  @override
  Future<Result<Alarm>> call(Alarm alarm) async {
    final normalized = alarm.copyWith(label: alarm.label.trim());
    final invalid = normalized.validate();
    if (invalid != null) return Result.err(invalid);

    final existing = await _repository.getAlarm(alarm.id);
    if (existing case Err(:final failure)) return Result.err(failure);
    return _repository.saveAlarm(normalized);
  }
}
