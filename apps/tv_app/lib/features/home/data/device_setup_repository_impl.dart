import '../../../core/platform/tv_platform.dart';
import '../domain/entities/wake_diagnostics.dart';
import '../domain/repositories/device_setup_repository.dart';

class DeviceSetupRepositoryImpl implements DeviceSetupRepository {
  const DeviceSetupRepositoryImpl(this._platform);

  final TvPlatform _platform;

  @override
  Future<bool> canWakeFromBackground() => _platform.hasOverlayPermission();

  @override
  Future<bool> openWakeSettings() => _platform.openOverlaySettings();

  @override
  Future<WakeDiagnostics> diagnose() async =>
      WakeDiagnostics.fromMap(await _platform.wakeDiagnostics());
}
