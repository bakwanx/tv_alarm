import 'package:shared/shared.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/repositories/alarm_repository.dart';
import '../datasources/alarm_remote_data_source.dart';

class AlarmRepositoryImpl implements AlarmRepository {
  const AlarmRepositoryImpl(this._remote);

  final AlarmRemoteDataSource _remote;

  @override
  Future<Result<List<Alarm>>> getAlarms() => guard(_remote.getAlarms);

  @override
  Future<Result<Alarm>> createAlarm(Alarm draft) =>
      guard(() => _remote.create(draft));

  @override
  Future<Result<Alarm>> updateAlarm(Alarm alarm) =>
      guard(() => _remote.update(alarm));

  @override
  Future<Result<void>> deleteAlarm(String id) =>
      guard(() => _remote.delete(id));
}
