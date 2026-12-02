import '../entities/otp_session.dart';
import '../entities/paired_device.dart';
import '../repositories/pairing_repository.dart';

class OpenPairingWindow {
  const OpenPairingWindow(this._repository);

  final PairingRepository _repository;

  OtpSession call() => _repository.openPairingWindow();
}

class ClosePairingWindow {
  const ClosePairingWindow(this._repository);

  final PairingRepository _repository;

  void call() => _repository.closePairingWindow();
}

class WatchOtpSession {
  const WatchOtpSession(this._repository);

  final PairingRepository _repository;

  Stream<OtpSession?> call() => _repository.watchOtpSession();
}

class WatchDevicePaired {
  const WatchDevicePaired(this._repository);

  final PairingRepository _repository;

  Stream<PairedDevice> call() => _repository.onDevicePaired;
}
