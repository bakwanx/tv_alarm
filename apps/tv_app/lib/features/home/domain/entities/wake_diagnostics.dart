import 'package:equatable/equatable.dart';

/// Everything on this TV that decides whether an alarm can wake it up.
class WakeDiagnostics extends Equatable {
  const WakeDiagnostics({
    required this.device,
    required this.sdkInt,
    required this.overlay,
    required this.exactAlarms,
    required this.notifications,
    required this.lowPowerStandbyBlocks,
  });

  final String device;
  final int sdkInt;

  /// "Display over other apps": open the alarm from the background.
  final bool overlay;

  /// AlarmManager may ring at the exact minute.
  final bool exactAlarms;

  /// Backup path: full-screen alarm notification.
  final bool notifications;

  /// Low Power Standby is on and cuts this app's wake-ups and network.
  final bool lowPowerStandbyBlocks;

  /// At least one way to put the alarm on screen from standby.
  bool get canShowAlarm => overlay || notifications;

  bool get allGood => canShowAlarm && exactAlarms && !lowPowerStandbyBlocks;

  static WakeDiagnostics fromMap(Map<Object?, Object?> map) => WakeDiagnostics(
    device: map['device'] as String? ?? 'Android TV',
    sdkInt: map['sdkInt'] as int? ?? 0,
    overlay: map['overlay'] as bool? ?? false,
    exactAlarms: map['exactAlarms'] as bool? ?? true,
    notifications:
        (map['notifications'] as bool? ?? false) &&
        (map['fullScreenIntent'] as bool? ?? false),
    lowPowerStandbyBlocks:
        (map['lowPowerStandby'] as bool? ?? false) &&
        !(map['lowPowerStandbyExempt'] as bool? ?? true),
  );

  @override
  List<Object?> get props => [
    device,
    sdkInt,
    overlay,
    exactAlarms,
    notifications,
    lowPowerStandbyBlocks,
  ];
}
