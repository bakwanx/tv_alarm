import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridge to the native Android code in `MainActivity.kt`:
/// exact alarms (AlarmManager), screen wake-up, overlay permission and the
/// Wi-Fi multicast lock needed to receive discovery broadcasts.
class TvPlatform {
  TvPlatform() {
    _channel.setMethodCallHandler(_onNativeCall);
  }

  static const _channel = MethodChannel('app.wakelist.tv/platform');

  final _firedAlarms = StreamController<String>.broadcast();

  /// Alarm ids delivered by the native alarm while the app is running.
  Stream<String> get firedAlarms => _firedAlarms.stream;

  Future<Object?> _onNativeCall(MethodCall call) async {
    if (call.method == 'onAlarmFired') {
      final alarmId = (call.arguments as Map?)?['alarmId'] as String?;
      if (alarmId != null) _firedAlarms.add(alarmId);
    }
    return null;
  }

  Future<void> scheduleAlarm({
    required String alarmId,
    required DateTime at,
    required String label,
  }) => _invoke('scheduleAlarm', {
    'alarmId': alarmId,
    'triggerAtMillis': at.millisecondsSinceEpoch,
    'label': label,
  });

  Future<void> cancelAlarm() => _invoke('cancelAlarm');

  /// The alarm id that launched the activity, consumed once.
  Future<String?> consumeLaunchAlarm() async {
    final result = await _invoke<Map<Object?, Object?>>('consumeLaunchAlarm');
    return result?['alarmId'] as String?;
  }

  /// Turns the screen on, shows over the lock screen and keeps it awake.
  Future<void> setAlarmWindowActive(bool active) =>
      _invoke('setAlarmWindowActive', {'active': active});

  Future<bool> hasOverlayPermission() async =>
      await _invoke<bool>('hasOverlayPermission') ?? true;

  Future<bool> openOverlaySettings() async =>
      await _invoke<bool>('openOverlaySettings') ?? false;

  Future<bool> canScheduleExactAlarms() async =>
      await _invoke<bool>('canScheduleExactAlarms') ?? true;

  Future<void> acquireMulticastLock() => _invoke('acquireMulticastLock');

  Future<void> releaseMulticastLock() => _invoke('releaseMulticastLock');

  Future<String?> deviceName() => _invoke<String>('deviceName');

  Future<Map<Object?, Object?>> wakeDiagnostics() async =>
      await _invoke<Map<Object?, Object?>>('wakeDiagnostics') ?? const {};

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      // Running in a test or on a platform without the native side.
      return null;
    } on PlatformException catch (e) {
      debugPrint('TvPlatform.$method failed: ${e.message}');
      return null;
    }
  }
}
