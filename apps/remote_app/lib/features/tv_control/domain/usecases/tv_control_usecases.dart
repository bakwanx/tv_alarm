import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/tv_control_repository.dart';

class GetTvStatus implements UseCase<TvStatus, NoParams> {
  const GetTvStatus(this._repository);

  final TvControlRepository _repository;

  @override
  Future<Result<TvStatus>> call([NoParams params = const NoParams()]) =>
      _repository.getStatus();
}

/// Rings the TV now, or after a delay (to test waking it from standby).
class TestAlarm implements UseCase<void, Duration?> {
  const TestAlarm(this._repository);

  final TvControlRepository _repository;

  @override
  Future<Result<void>> call([Duration? delay]) =>
      _repository.testAlarm(delay: delay);
}

class StopRinging implements UseCase<void, NoParams> {
  const StopRinging(this._repository);

  final TvControlRepository _repository;

  @override
  Future<Result<void>> call([NoParams params = const NoParams()]) =>
      _repository.stopRinging();
}

class SnoozeRinging implements UseCase<UpcomingAlarm, Duration> {
  const SnoozeRinging(this._repository);

  final TvControlRepository _repository;

  @override
  Future<Result<UpcomingAlarm>> call([
    Duration duration = const Duration(minutes: 10),
  ]) => _repository.snooze(duration);
}
