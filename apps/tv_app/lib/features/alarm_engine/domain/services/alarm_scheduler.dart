import 'package:shared/shared.dart';

/// OS-level alarm that can wake the TV and (re)launch the app even when it
/// is in the background or the device is idle.
abstract interface class AlarmScheduler {
  /// Replaces any previously scheduled alarm with [upcoming].
  Future<void> schedule(UpcomingAlarm upcoming);

  Future<void> cancel();

  /// Alarm ids delivered by the OS while the app is running.
  Stream<String> get firedAlarms;

  /// The alarm id that launched the app, if any (consumed once).
  Future<String?> consumeLaunchAlarm();

  /// Wakes the screen / keeps it on while an alarm rings.
  Future<void> setAlarmWindowActive(bool active);
}
