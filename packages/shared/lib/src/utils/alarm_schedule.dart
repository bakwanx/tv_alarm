import '../entities/alarm.dart';
import '../entities/upcoming_alarm.dart';

/// Finds the enabled alarm that rings first after [from], if any.
UpcomingAlarm? findNextAlarm(Iterable<Alarm> alarms, DateTime from) {
  UpcomingAlarm? next;
  for (final alarm in alarms) {
    if (!alarm.enabled) continue;
    final at = alarm.nextOccurrence(from);
    if (next == null || at.isBefore(next.at)) {
      next = UpcomingAlarm(alarm: alarm, at: at);
    }
  }
  return next;
}

/// "in 7 h 05 min", "in 12 min", "in less than a minute".
String formatTimeUntil(DateTime target, DateTime now) {
  final diff = target.difference(now);
  if (diff.inMinutes < 1) return 'in less than a minute';
  final days = diff.inDays;
  final hours = diff.inHours % 24;
  final minutes = diff.inMinutes % 60;
  if (days > 0) return 'in $days d $hours h';
  if (hours > 0) return 'in $hours h ${minutes.toString().padLeft(2, '0')} min';
  return 'in $minutes min';
}
