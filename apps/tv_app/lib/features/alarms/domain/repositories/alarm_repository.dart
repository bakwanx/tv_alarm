import 'package:shared/shared.dart';

abstract interface class AlarmRepository {
  /// Emits the current alarms, then again after every change.
  Stream<List<Alarm>> watchAlarms();

  Future<Result<List<Alarm>>> getAlarms();

  Future<Result<Alarm>> getAlarm(String id);

  /// Inserts or replaces [alarm].
  Future<Result<Alarm>> saveAlarm(Alarm alarm);

  Future<Result<void>> deleteAlarm(String id);
}
