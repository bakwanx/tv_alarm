import 'package:shared/shared.dart';

import '../repositories/alarm_repository.dart';

class WatchAlarms {
  const WatchAlarms(this._repository);

  final AlarmRepository _repository;

  Stream<List<Alarm>> call() => _repository.watchAlarms();
}
