import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/alarms/data/datasources/alarm_remote_data_source.dart';
import '../../features/alarms/data/repositories/alarm_repository_impl.dart';
import '../../features/alarms/domain/repositories/alarm_repository.dart';
import '../../features/alarms/domain/usecases/alarm_usecases.dart';
import '../../features/alarms/presentation/cubit/alarms_cubit.dart';
import '../../features/connection/data/datasources/connection_remote_data_source.dart';
import '../../features/connection/data/datasources/session_local_data_source.dart';
import '../../features/connection/data/datasources/tv_discovery_data_source.dart';
import '../../features/connection/data/repositories/connection_repository_impl.dart';
import '../../features/connection/domain/repositories/connection_repository.dart';
import '../../features/connection/domain/usecases/connection_usecases.dart';
import '../../features/connection/presentation/cubit/discovery_cubit.dart';
import '../../features/connection/presentation/cubit/session_cubit.dart';
import '../../features/playlist/data/datasources/playlist_remote_data_source.dart';
import '../../features/playlist/data/datasources/youtube_metadata_data_source.dart';
import '../../features/playlist/data/repositories/playlist_repository_impl.dart';
import '../../features/playlist/domain/repositories/playlist_repository.dart';
import '../../features/playlist/domain/usecases/playlist_usecases.dart';
import '../../features/playlist/presentation/cubit/add_video_cubit.dart';
import '../../features/playlist/presentation/cubit/playlist_cubit.dart';
import '../../features/tv_control/data/tv_control_repository_impl.dart';
import '../../features/tv_control/domain/repositories/tv_control_repository.dart';
import '../../features/tv_control/domain/usecases/tv_control_usecases.dart';
import '../../features/tv_control/presentation/cubit/tv_status_cubit.dart';
import '../network/api_client.dart';
import '../network/session_holder.dart';
import '../platform/remote_platform.dart';

/// Service locator.
final sl = GetIt.instance;

void configureDependencies() {
  // Core
  sl
    ..registerLazySingleton(http.Client.new)
    ..registerLazySingleton(SessionHolder.new)
    ..registerLazySingleton(SharedPreferencesAsync.new)
    ..registerLazySingleton(RemotePlatform.new)
    ..registerLazySingleton(() => ApiClient(sl(), sl()));

  // Data sources
  sl
    ..registerLazySingleton(TvDiscoveryDataSource.new)
    ..registerLazySingleton(() => ConnectionRemoteDataSource(sl()))
    ..registerLazySingleton(() => SessionLocalDataSource(sl()))
    ..registerLazySingleton(() => AlarmRemoteDataSource(sl()))
    ..registerLazySingleton(() => PlaylistRemoteDataSource(sl()))
    ..registerLazySingleton(() => YoutubeMetadataDataSource(sl()));

  // Repositories
  sl
    ..registerLazySingleton<ConnectionRepository>(
      () => ConnectionRepositoryImpl(
        discovery: sl(),
        remote: sl(),
        local: sl(),
        sessionHolder: sl(),
        apiClient: sl(),
        platform: sl(),
      ),
    )
    ..registerLazySingleton<AlarmRepository>(() => AlarmRepositoryImpl(sl()))
    ..registerLazySingleton<PlaylistRepository>(
      () => PlaylistRepositoryImpl(sl()),
    )
    ..registerLazySingleton<VideoMetadataRepository>(
      () => VideoMetadataRepositoryImpl(sl()),
    )
    ..registerLazySingleton<TvControlRepository>(
      () => TvControlRepositoryImpl(sl()),
    );

  // Use cases
  sl
    ..registerLazySingleton(() => DiscoverTvs(sl()))
    ..registerLazySingleton(() => FindTvByAddress(sl()))
    ..registerLazySingleton(() => PairWithTv(sl()))
    ..registerLazySingleton(() => RestoreSession(sl()))
    ..registerLazySingleton(() => Disconnect(sl()))
    ..registerLazySingleton(() => WatchSessionRevoked(sl()))
    ..registerLazySingleton(() => GetAlarms(sl()))
    ..registerLazySingleton(() => SaveAlarm(sl()))
    ..registerLazySingleton(() => SetAlarmEnabled(sl()))
    ..registerLazySingleton(() => DeleteAlarm(sl()))
    ..registerLazySingleton(() => GetPlaylist(sl()))
    ..registerLazySingleton(() => PreviewVideo(sl()))
    ..registerLazySingleton(() => AddVideo(sl()))
    ..registerLazySingleton(() => RemoveVideo(sl()))
    ..registerLazySingleton(() => ReorderPlaylist(sl()))
    ..registerLazySingleton(() => GetTvStatus(sl()))
    ..registerLazySingleton(() => TestAlarm(sl()))
    ..registerLazySingleton(() => StopRinging(sl()))
    ..registerLazySingleton(() => SnoozeRinging(sl()));

  // Cubits
  sl
    ..registerFactory(
      () => SessionCubit(
        restoreSession: sl(),
        disconnect: sl(),
        watchSessionRevoked: sl(),
      ),
    )
    ..registerFactory(
      () => DiscoveryCubit(discoverTvs: sl(), findTvByAddress: sl()),
    )
    ..registerFactory(
      () => AlarmsCubit(
        getAlarms: sl(),
        setAlarmEnabled: sl(),
        deleteAlarm: sl(),
      ),
    )
    ..registerFactory(
      () => PlaylistCubit(
        getPlaylist: sl(),
        removeVideo: sl(),
        reorderPlaylist: sl(),
      ),
    )
    ..registerFactory(() => AddVideoCubit(previewVideo: sl(), addVideo: sl()))
    ..registerFactory(
      () => TvStatusCubit(
        getTvStatus: sl(),
        testAlarm: sl(),
        stopRinging: sl(),
        snoozeRinging: sl(),
      ),
    );
}
