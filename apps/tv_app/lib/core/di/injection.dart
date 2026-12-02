import 'package:get_it/get_it.dart';

import '../../features/alarm_engine/data/platform_alarm_scheduler.dart';
import '../../features/alarm_engine/domain/services/alarm_engine.dart';
import '../../features/alarm_engine/domain/services/alarm_scheduler.dart';
import '../../features/alarm_engine/domain/usecases/get_tv_status.dart';
import '../../features/alarm_engine/domain/usecases/ringing_usecases.dart';
import '../../features/alarm_engine/presentation/cubit/ringing_cubit.dart';
import '../../features/alarms/data/datasources/alarm_local_data_source.dart';
import '../../features/alarms/data/repositories/alarm_repository_impl.dart';
import '../../features/alarms/domain/repositories/alarm_repository.dart';
import '../../features/alarms/domain/usecases/create_alarm.dart';
import '../../features/alarms/domain/usecases/delete_alarm.dart';
import '../../features/alarms/domain/usecases/get_alarms.dart';
import '../../features/alarms/domain/usecases/update_alarm.dart';
import '../../features/alarms/domain/usecases/watch_alarms.dart';
import '../../features/home/data/device_setup_repository_impl.dart';
import '../../features/home/domain/repositories/device_setup_repository.dart';
import '../../features/home/domain/usecases/device_setup_usecases.dart';
import '../../features/home/presentation/cubit/home_cubit.dart';
import '../../features/home/presentation/cubit/wake_check_cubit.dart';
import '../../features/pairing/data/datasources/paired_device_local_data_source.dart';
import '../../features/pairing/data/repositories/pairing_repository_impl.dart';
import '../../features/pairing/domain/repositories/pairing_repository.dart';
import '../../features/pairing/domain/usecases/authenticate_device.dart';
import '../../features/pairing/domain/usecases/open_pairing_window.dart';
import '../../features/pairing/domain/usecases/pair_device.dart';
import '../../features/pairing/domain/usecases/paired_devices.dart';
import '../../features/pairing/presentation/cubit/paired_devices_cubit.dart';
import '../../features/pairing/presentation/cubit/pairing_cubit.dart';
import '../../features/playlist/data/datasources/playlist_local_data_source.dart';
import '../../features/playlist/data/repositories/playlist_repository_impl.dart';
import '../../features/playlist/domain/repositories/playlist_repository.dart';
import '../../features/playlist/domain/usecases/add_playlist_item.dart';
import '../../features/playlist/domain/usecases/get_playlist.dart';
import '../../features/playlist/domain/usecases/remove_playlist_item.dart';
import '../../features/playlist/domain/usecases/reorder_playlist.dart';
import '../../features/playlist/domain/usecases/watch_playlist.dart';
import '../../features/remote_api/delivery/api_server.dart';
import '../../features/remote_api/delivery/discovery_responder.dart';
import '../../features/remote_api/presentation/cubit/server_cubit.dart';
import '../database/app_database.dart';
import '../device/tv_identity.dart';
import '../platform/tv_platform.dart';

/// Service locator.
final sl = GetIt.instance;

Future<void> configureDependencies() async {
  // Core
  final database = await AppDatabase.open();
  final platform = TvPlatform();
  sl
    ..registerSingleton(database)
    ..registerSingleton(platform)
    ..registerSingleton(await TvIdentity.load(database, platform));

  // Data sources
  sl
    ..registerLazySingleton(() => AlarmLocalDataSource(sl()))
    ..registerLazySingleton(() => PlaylistLocalDataSource(sl()))
    ..registerLazySingleton(() => PairedDeviceLocalDataSource(sl()));

  // Repositories & services
  sl
    ..registerLazySingleton<AlarmRepository>(() => AlarmRepositoryImpl(sl()))
    ..registerLazySingleton<PlaylistRepository>(
      () => PlaylistRepositoryImpl(sl()),
    )
    ..registerLazySingleton<PairingRepository>(
      () => PairingRepositoryImpl(sl()),
    )
    ..registerLazySingleton<DeviceSetupRepository>(
      () => DeviceSetupRepositoryImpl(sl()),
    )
    ..registerLazySingleton<AlarmScheduler>(() => PlatformAlarmScheduler(sl()))
    ..registerLazySingleton(
      () => AlarmEngine(alarmRepository: sl(), scheduler: sl()),
    );

  // Use cases
  sl
    ..registerLazySingleton(() => WatchAlarms(sl()))
    ..registerLazySingleton(() => GetAlarms(sl()))
    ..registerLazySingleton(() => CreateAlarm(sl()))
    ..registerLazySingleton(() => UpdateAlarm(sl()))
    ..registerLazySingleton(() => DeleteAlarm(sl()))
    ..registerLazySingleton(() => WatchPlaylist(sl()))
    ..registerLazySingleton(() => GetPlaylist(sl()))
    ..registerLazySingleton(() => AddPlaylistItem(sl()))
    ..registerLazySingleton(() => RemovePlaylistItem(sl()))
    ..registerLazySingleton(() => ReorderPlaylist(sl()))
    ..registerLazySingleton(() => OpenPairingWindow(sl()))
    ..registerLazySingleton(() => ClosePairingWindow(sl()))
    ..registerLazySingleton(() => WatchOtpSession(sl()))
    ..registerLazySingleton(() => WatchDevicePaired(sl()))
    ..registerLazySingleton(() => PairDevice(sl()))
    ..registerLazySingleton(() => AuthenticateDevice(sl()))
    ..registerLazySingleton(() => WatchPairedDevices(sl()))
    ..registerLazySingleton(() => RevokeDevice(sl()))
    ..registerLazySingleton(() => WatchRinging(sl()))
    ..registerLazySingleton(() => WatchUpcomingAlarm(sl()))
    ..registerLazySingleton(() => TriggerTestAlarm(sl()))
    ..registerLazySingleton(() => StopRinging(sl()))
    ..registerLazySingleton(() => SnoozeRinging(sl()))
    ..registerLazySingleton(() => GetTvStatus(sl(), sl()))
    ..registerLazySingleton(() => CheckWakePermission(sl()))
    ..registerLazySingleton(() => OpenWakePermissionSettings(sl()))
    ..registerLazySingleton(() => GetWakeDiagnostics(sl()));

  // Delivery (LAN API)
  sl
    ..registerLazySingleton(
      () => ApiServer(
        identity: sl(),
        pairDevice: sl(),
        authenticateDevice: sl(),
        revokeDevice: sl(),
        getAlarms: sl(),
        createAlarm: sl(),
        updateAlarm: sl(),
        deleteAlarm: sl(),
        getPlaylist: sl(),
        addPlaylistItem: sl(),
        removePlaylistItem: sl(),
        reorderPlaylist: sl(),
        getTvStatus: sl(),
        triggerTestAlarm: sl(),
        stopRinging: sl(),
        snoozeRinging: sl(),
      ),
    )
    ..registerLazySingleton(
      () => DiscoveryResponder(identity: sl(), platform: sl()),
    );

  // Cubits
  sl
    ..registerFactory(() => ServerCubit(apiServer: sl(), discovery: sl()))
    ..registerFactory(
      () => RingingCubit(
        watchRinging: sl(),
        getPlaylist: sl(),
        stopRinging: sl(),
        snoozeRinging: sl(),
      ),
    )
    ..registerFactory(
      () => HomeCubit(
        watchAlarms: sl(),
        watchUpcomingAlarm: sl(),
        watchPlaylist: sl(),
        watchPairedDevices: sl(),
        checkWakePermission: sl(),
        triggerTestAlarm: sl(),
      ),
    )
    ..registerFactory(
      () => WakeCheckCubit(
        getWakeDiagnostics: sl(),
        openWakePermissionSettings: sl(),
        triggerTestAlarm: sl(),
      ),
    )
    ..registerFactory(
      () => PairingCubit(
        openPairingWindow: sl(),
        closePairingWindow: sl(),
        watchOtpSession: sl(),
        watchDevicePaired: sl(),
      ),
    )
    ..registerFactory(
      () => PairedDevicesCubit(watchPairedDevices: sl(), revokeDevice: sl()),
    );
}
