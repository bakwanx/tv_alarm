import '../entities/wake_diagnostics.dart';

/// One-time device settings the alarm depends on.
abstract interface class DeviceSetupRepository {
  /// Whether the app may bring itself to the front when an alarm rings while
  /// another app is open ("Display over other apps" on Android).
  Future<bool> canWakeFromBackground();

  /// Opens the system screen to grant [canWakeFromBackground].
  /// Returns false when the TV has no such screen.
  Future<bool> openWakeSettings();

  Future<WakeDiagnostics> diagnose();
}
