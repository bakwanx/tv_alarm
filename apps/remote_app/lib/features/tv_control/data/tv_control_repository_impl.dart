import 'package:shared/shared.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/repositories/tv_control_repository.dart';

class TvControlRepositoryImpl implements TvControlRepository {
  const TvControlRepositoryImpl(this._client);

  final ApiClient _client;

  @override
  Future<Result<TvStatus>> getStatus() => guard(() async {
    final json = await _client.get(ApiRoutes.status);
    return TvStatus.fromJson((json as Map).cast());
  });

  @override
  Future<Result<void>> testAlarm({Duration? delay}) => guard(
    () => _client.post(ApiRoutes.ringingTest, {
      if (delay != null) 'delaySeconds': delay.inSeconds,
    }),
  );

  @override
  Future<Result<void>> stopRinging() =>
      guard(() => _client.post(ApiRoutes.ringingStop));

  @override
  Future<Result<UpcomingAlarm>> snooze(Duration duration) => guard(() async {
    final json = await _client.post(ApiRoutes.ringingSnooze, {
      'minutes': duration.inMinutes,
    });
    return UpcomingAlarm.fromJson((json as Map).cast());
  });
}
