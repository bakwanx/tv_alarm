import 'package:equatable/equatable.dart';
import 'package:shared/shared.dart';

/// An alarm that is ringing right now.
class RingingSession extends Equatable {
  const RingingSession({
    required this.alarm,
    required this.startedAt,
    this.isTest = false,
    this.isSnooze = false,
  });

  final Alarm alarm;
  final DateTime startedAt;
  final bool isTest;
  final bool isSnooze;

  String get title {
    if (alarm.label.isNotEmpty) return alarm.label;
    return isTest ? 'Test alarm' : 'Good morning';
  }

  @override
  List<Object?> get props => [alarm, startedAt, isTest, isSnooze];
}
