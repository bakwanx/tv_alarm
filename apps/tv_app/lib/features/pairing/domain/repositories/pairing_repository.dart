import 'package:shared/shared.dart';

import '../entities/otp_session.dart';
import '../entities/paired_device.dart';
import '../entities/pairing_grant.dart';

abstract interface class PairingRepository {
  /// Emits the current code (null while the pairing screen is closed).
  Stream<OtpSession?> watchOtpSession();

  /// Opens (or refreshes) the pairing window with a brand new code.
  OtpSession openPairingWindow();

  /// Closes the pairing window: no code is accepted until reopened.
  void closePairingWindow();

  /// Emits every time a phone pairs successfully.
  Stream<PairedDevice> get onDevicePaired;

  Future<Result<PairingGrant>> pair(PairRequest request);

  /// Resolves a bearer token to the device it belongs to.
  Future<Result<PairedDevice>> authenticate(String token);

  Stream<List<PairedDevice>> watchPairedDevices();

  Future<Result<void>> revoke(String deviceId);
}
