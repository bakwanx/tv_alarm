/// Constants of the Wakelist LAN protocol, shared by the TV (server) and the
/// remote (client). Bump [apiVersion] on breaking changes.
abstract final class WakelistProtocol {
  static const int apiVersion = 1;

  /// TCP port of the TV's HTTP API.
  static const int httpPort = 47800;

  /// UDP port the TV listens on for discovery broadcasts.
  static const int discoveryPort = 47801;

  /// Length of the pairing code displayed on the TV.
  static const int otpLength = 5;

  /// How long one pairing code stays valid before the TV rotates it.
  static const Duration otpValidity = Duration(minutes: 2);

  /// Wrong guesses allowed per code before the TV locks pairing briefly.
  static const int maxOtpAttempts = 5;

  /// How long pairing is locked after [maxOtpAttempts] wrong guesses.
  static const Duration otpLockout = Duration(seconds: 30);

  /// Id of the synthetic alarm used by "Test alarm" and the wake-up test.
  static const String testAlarmId = '__test__';
}
