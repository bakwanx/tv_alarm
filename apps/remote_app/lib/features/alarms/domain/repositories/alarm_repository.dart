import 'package:shared/shared.dart';

abstract interface class AlarmRepository {
  Future<Result<List<Alarm>>> getAlarms();

  /// Creates the alarm on the TV; the TV assigns the id.
  Future<Result<Alarm>> createAlarm(Alarm draft);

  Future<Result<Alarm>> updateAlarm(Alarm alarm);

  Future<Result<void>> deleteAlarm(String id);
}
