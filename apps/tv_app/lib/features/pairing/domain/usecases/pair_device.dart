import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/pairing_grant.dart';
import '../repositories/pairing_repository.dart';

class PairDevice implements UseCase<PairingGrant, PairRequest> {
  const PairDevice(this._repository);

  final PairingRepository _repository;

  @override
  Future<Result<PairingGrant>> call(PairRequest request) {
    final otpPattern = RegExp('^\\d{${WakelistProtocol.otpLength}}\$');
    if (!otpPattern.hasMatch(request.otp)) {
      return Future.value(
        const Result.err(
          PairingFailure(
            'Enter the ${WakelistProtocol.otpLength}-digit code shown on the TV.',
            code: ApiErrorCode.invalidOtp,
          ),
        ),
      );
    }
    if (request.deviceId.isEmpty || request.deviceId.length > 64) {
      return Future.value(
        const Result.err(ValidationFailure('Invalid device id.')),
      );
    }
    return _repository.pair(request);
  }
}
