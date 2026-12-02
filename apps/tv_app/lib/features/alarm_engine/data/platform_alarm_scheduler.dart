import 'package:shared/shared.dart';

import '../../../core/platform/tv_platform.dart';
import '../domain/services/alarm_scheduler.dart';

/// [AlarmScheduler] backed by Android's AlarmManager (see `AlarmScheduler.kt`).
class PlatformAlarmScheduler implements AlarmScheduler {
  const PlatformAlarmScheduler(this._platform);

  final TvPlatform _platform;

  @override
  Future<void> schedule(UpcomingAlarm upcoming) => _platform.scheduleAlarm(
    alarmId: upcoming.alarm.id,
    at: upcoming.at,
    label: upcoming.alarm.label,
  );

  @override
  Future<void> cancel() => _platform.cancelAlarm();

  @override
  Stream<String> get firedAlarms => _platform.firedAlarms;

  @override
  Future<String?> consumeLaunchAlarm() => _platform.consumeLaunchAlarm();

  @override
  Future<void> setAlarmWindowActive(bool active) =>
      _platform.setAlarmWindowActive(active);
}
