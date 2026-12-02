import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/alarm_repository.dart';

/// Creates a new alarm. Any id on the draft is replaced by a fresh one.
class CreateAlarm implements UseCase<Alarm, Alarm> {
  const CreateAlarm(this._repository);

  static const maxAlarms = 50;

  final AlarmRepository _repository;

  @override
  Future<Result<Alarm>> call(Alarm draft) async {
    final alarm = draft.copyWith(
      id: IdGenerator.generate(),
      label: draft.label.trim(),
    );
    final invalid = alarm.validate();
    if (invalid != null) return Result.err(invalid);

    final existing = await _repository.getAlarms();
    if ((existing.valueOrNull?.length ?? 0) >= maxAlarms) {
      return const Result.err(
        ValidationFailure('You can have up to $maxAlarms alarms.'),
      );
    }
    return _repository.saveAlarm(alarm);
  }
}
