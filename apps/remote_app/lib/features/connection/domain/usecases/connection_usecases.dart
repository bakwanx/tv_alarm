import 'package:shared/shared.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/discovered_tv.dart';
import '../entities/tv_session.dart';
import '../repositories/connection_repository.dart';

class DiscoverTvs {
  const DiscoverTvs(this._repository);

  final ConnectionRepository _repository;

  Stream<DiscoveredTv> call() => _repository.discover();
}

/// Parses "192.168.1.20" or "192.168.1.20:47800" and checks a TV is there.
class FindTvByAddress implements UseCase<DiscoveredTv, String> {
  const FindTvByAddress(this._repository);

  final ConnectionRepository _repository;

  @override
  Future<Result<DiscoveredTv>> call(String input) {
    final text = input.trim();
    final match = RegExp(
      r'^([a-zA-Z0-9.\-]+)(?::(\d{1,5}))?$',
    ).firstMatch(text);
    if (match == null) {
      return Future.value(
        const Result.err(
          ValidationFailure(
            'Enter the address shown on the TV, e.g. 192.168.1.20',
          ),
        ),
      );
    }
    final port =
        int.tryParse(match.group(2) ?? '') ?? WakelistProtocol.httpPort;
    return _repository.probe(match.group(1)!, port);
  }
}

class PairParams {
  const PairParams({required this.tv, required this.otp});

  final DiscoveredTv tv;
  final String otp;
}

class PairWithTv implements UseCase<TvSession, PairParams> {
  const PairWithTv(this._repository);

  final ConnectionRepository _repository;

  @override
  Future<Result<TvSession>> call(PairParams params) {
    final otp = params.otp.trim();
    if (!RegExp('^\\d{${WakelistProtocol.otpLength}}\$').hasMatch(otp)) {
      return Future.value(
        const Result.err(
          ValidationFailure(
            'Enter the ${WakelistProtocol.otpLength}-digit code from the TV.',
          ),
        ),
      );
    }
    return _repository.pair(params.tv, otp);
  }
}

class RestoreSession {
  const RestoreSession(this._repository);

  final ConnectionRepository _repository;

  Future<TvSession?> call() => _repository.restoreSession();
}

class Disconnect {
  const Disconnect(this._repository);

  final ConnectionRepository _repository;

  Future<void> call({bool notifyTv = true}) =>
      _repository.disconnect(notifyTv: notifyTv);
}

class WatchSessionRevoked {
  const WatchSessionRevoked(this._repository);

  final ConnectionRepository _repository;

  Stream<void> call() => _repository.onSessionRevoked;
}
