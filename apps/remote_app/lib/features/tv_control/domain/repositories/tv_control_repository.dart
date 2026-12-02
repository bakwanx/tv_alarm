import 'package:shared/shared.dart';

abstract interface class TvControlRepository {
  Future<Result<TvStatus>> getStatus();

  /// Starts ringing with the current playlist, now or after [delay].
  Future<Result<void>> testAlarm({Duration? delay});

  Future<Result<void>> stopRinging();

  Future<Result<UpcomingAlarm>> snooze(Duration duration);
}
