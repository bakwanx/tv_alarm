import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/paired_device.dart';
import '../repositories/pairing_repository.dart';

class WatchPairedDevices {
  const WatchPairedDevices(this._repository);

  final PairingRepository _repository;

  Stream<List<PairedDevice>> call() => _repository.watchPairedDevices();
}

class RevokeDevice implements UseCase<void, String> {
  const RevokeDevice(this._repository);

  final PairingRepository _repository;

  @override
  Future<Result<void>> call(String deviceId) => _repository.revoke(deviceId);
}
