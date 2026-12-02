import 'package:equatable/equatable.dart';

import '../core/failure.dart';
import 'weekday.dart';

/// An alarm that plays the playlist on the TV at [hour]:[minute] (TV local
/// time) on the selected [days]. An alarm without days rings once and is
/// then switched off automatically.
class Alarm extends Equatable {
  const Alarm({
    required this.id,
    required this.hour,
    required this.minute,
    this.label = '',
    this.days = const {},
    this.enabled = true,
  });

  static const int maxLabelLength = 40;

  final String id;
  final String label;
  final int hour;
  final int minute;
  final Set<Weekday> days;
  final bool enabled;

  bool get isRepeating => days.isNotEmpty;

  /// 24h "HH:mm".
  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Days of week ordered Monday -> Sunday.
  List<Weekday> get sortedDays =>
      Weekday.values.where(days.contains).toList(growable: false);

  /// Human readable repeat rule: "Every day", "Weekdays", "Mon, Wed", ...
  String get repeatLabel {
    if (days.isEmpty) return 'Once';
    if (days.length == 7) return 'Every day';
    if (days.length == 5 && days.containsAll(Weekday.workdays)) {
      return 'Weekdays';
    }
    if (days.length == 2 && days.containsAll(Weekday.weekend)) {
      return 'Weekends';
    }
    return sortedDays.map((d) => d.shortLabel).join(', ');
  }

  /// The first moment strictly after [from] at which this alarm would ring,
  /// ignoring [enabled].
  DateTime nextOccurrence(DateTime from) {
    // 8 iterations cover "same weekday next week" when today's slot passed.
    for (var offset = 0; offset <= 7; offset++) {
      final candidate = DateTime(
        from.year,
        from.month,
        from.day + offset,
        hour,
        minute,
      );
      if (!candidate.isAfter(from)) continue;
      if (days.isEmpty || days.contains(Weekday.of(candidate))) {
        return candidate;
      }
    }
    // Unreachable: within 8 days every weekday occurs at least once.
    throw StateError('No occurrence found for alarm $id');
  }

  /// Returns a [ValidationFailure] when the alarm is not valid, else null.
  ValidationFailure? validate() {
    if (id.trim().isEmpty) return const ValidationFailure('Missing alarm id.');
    if (hour < 0 || hour > 23) {
      return const ValidationFailure('Hour must be between 0 and 23.');
    }
    if (minute < 0 || minute > 59) {
      return const ValidationFailure('Minute must be between 0 and 59.');
    }
    if (label.length > maxLabelLength) {
      return const ValidationFailure(
        'Label is too long (max $maxLabelLength characters).',
      );
    }
    return null;
  }

  Alarm copyWith({
    String? id,
    String? label,
    int? hour,
    int? minute,
    Set<Weekday>? days,
    bool? enabled,
  }) {
    return Alarm(
      id: id ?? this.id,
      label: label ?? this.label,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      days: days ?? this.days,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'hour': hour,
    'minute': minute,
    'days': sortedDays.map((d) => d.isoValue).toList(),
    'enabled': enabled,
  };

  factory Alarm.fromJson(Map<String, Object?> json) {
    final rawDays = json['days'] as List<Object?>? ?? const [];
    return Alarm(
      id: json['id'] as String? ?? '',
      label: (json['label'] as String? ?? '').trim(),
      hour: (json['hour'] as num).toInt(),
      minute: (json['minute'] as num).toInt(),
      days: rawDays
          .whereType<num>()
          .map((v) => v.toInt())
          .where((v) => v >= 1 && v <= 7)
          .map(Weekday.fromIso)
          .toSet(),
      enabled: json['enabled'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [id, label, hour, minute, days, enabled];
}
