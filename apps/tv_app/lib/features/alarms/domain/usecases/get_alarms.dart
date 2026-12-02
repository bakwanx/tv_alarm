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
