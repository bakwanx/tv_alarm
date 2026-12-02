import '../entities/wake_diagnostics.dart';
import '../repositories/device_setup_repository.dart';

class CheckWakePermission {
  const CheckWakePermission(this._repository);

  final DeviceSetupRepository _repository;

  Future<bool> call() => _repository.canWakeFromBackground();
}

class GetWakeDiagnostics {
  const GetWakeDiagnostics(this._repository);

  final DeviceSetupRepository _repository;

  Future<WakeDiagnostics> call() => _repository.diagnose();
}

class OpenWakePermissionSettings {
  const OpenWakePermissionSettings(this._repository);

  final DeviceSetupRepository _repository;

  Future<bool> call() => _repository.openWakeSettings();
}
