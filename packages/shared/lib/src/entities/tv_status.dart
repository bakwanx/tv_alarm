import 'package:equatable/equatable.dart';

import 'upcoming_alarm.dart';

/// Live state of the TV, polled by the remote.
class TvStatus extends Equatable {
  const TvStatus({
    required this.isRinging,
    required this.serverTime,
    this.ringingLabel,
    this.upcoming,
    this.playlistLength = 0,
  });

  final bool isRinging;
  final String? ringingLabel;
  final UpcomingAlarm? upcoming;
  final int playlistLength;

  /// The TV clock, so the remote can warn about a clock mismatch.
  final DateTime serverTime;

  Map<String, Object?> toJson() => {
    'isRinging': isRinging,
    'ringingLabel': ringingLabel,
    'upcoming': upcoming?.toJson(),
    'playlistLength': playlistLength,
    'serverTime': serverTime.millisecondsSinceEpoch,
  };

  factory TvStatus.fromJson(Map<String, Object?> json) {
    final upcoming = json['upcoming'] as Map<String, Object?>?;
    return TvStatus(
      isRinging: json['isRinging'] as bool? ?? false,
      ringingLabel: json['ringingLabel'] as String?,
      upcoming: upcoming == null ? null : UpcomingAlarm.fromJson(upcoming),
      playlistLength: (json['playlistLength'] as num?)?.toInt() ?? 0,
      serverTime: DateTime.fromMillisecondsSinceEpoch(
        (json['serverTime'] as num).toInt(),
      ),
    );
  }

  @override
  List<Object?> get props => [
    isRinging,
    ringingLabel,
    upcoming,
    playlistLength,
    serverTime,
  ];
}
