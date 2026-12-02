import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/paired_device.dart';
import '../repositories/pairing_repository.dart';

class AuthenticateDevice implements UseCase<PairedDevice, String> {
  const AuthenticateDevice(this._repository);

  final PairingRepository _repository;

  @override
  Future<Result<PairedDevice>> call(String token) =>
      _repository.authenticate(token);
}
