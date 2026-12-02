import 'package:equatable/equatable.dart';

import 'alarm.dart';

/// The next moment an [alarm] will ring.
class UpcomingAlarm extends Equatable {
  const UpcomingAlarm({
    required this.alarm,
    required this.at,
    this.isSnooze = false,
  });

  final Alarm alarm;
  final DateTime at;

  /// True when this is a snoozed alarm ringing again.
  final bool isSnooze;

  Map<String, Object?> toJson() => {
    'alarm': alarm.toJson(),
    'at': at.millisecondsSinceEpoch,
    'isSnooze': isSnooze,
  };

  factory UpcomingAlarm.fromJson(Map<String, Object?> json) => UpcomingAlarm(
    alarm: Alarm.fromJson(json['alarm'] as Map<String, Object?>),
    at: DateTime.fromMillisecondsSinceEpoch((json['at'] as num).toInt()),
    isSnooze: json['isSnooze'] as bool? ?? false,
  );

  @override
  List<Object?> get props => [alarm, at, isSnooze];
}
