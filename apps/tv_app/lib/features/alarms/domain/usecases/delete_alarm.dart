import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/alarm_repository.dart';

class DeleteAlarm implements UseCase<void, String> {
  const DeleteAlarm(this._repository);

  final AlarmRepository _repository;

  @override
  Future<Result<void>> call(String id) => _repository.deleteAlarm(id);
}
