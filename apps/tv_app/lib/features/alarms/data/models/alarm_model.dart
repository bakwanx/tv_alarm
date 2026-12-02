import 'package:shared/shared.dart';

/// Maps [Alarm] to and from its `alarms` table row.
abstract final class AlarmModel {
  static Alarm fromRow(Map<String, Object?> row) {
    final rawDays = (row['days'] as String? ?? '')
        .split(',')
        .map(int.tryParse)
        .whereType<int>()
        .where((v) => v >= 1 && v <= 7);
    return Alarm(
      id: row['id'] as String,
      label: row['label'] as String? ?? '',
      hour: row['hour'] as int,
      minute: row['minute'] as int,
      days: rawDays.map(Weekday.fromIso).toSet(),
      enabled: (row['enabled'] as int? ?? 1) == 1,
    );
  }

  static Map<String, Object?> toRow(Alarm alarm) => {
    'id': alarm.id,
    'label': alarm.label,
    'hour': alarm.hour,
    'minute': alarm.minute,
    'days': alarm.sortedDays.map((d) => d.isoValue).join(','),
    'enabled': alarm.enabled ? 1 : 0,
  };
}
