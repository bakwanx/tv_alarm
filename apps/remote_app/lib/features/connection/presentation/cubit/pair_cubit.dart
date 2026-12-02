import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../domain/entities/discovered_tv.dart';
import '../../domain/entities/tv_session.dart';
import '../../domain/usecases/connection_usecases.dart';

enum PairStatus { idle, submitting, success, failure }

class PairState extends Equatable {
  const PairState({
    this.status = PairStatus.idle,
    this.message,
    this.session,
    this.attempt = 0,
  });

  final PairStatus status;
  final String? message;
  final TvSession? session;

  /// Bumped on every failure so the UI can replay its shake animation.
  final int attempt;

  @override
  List<Object?> get props => [status, message, session, attempt];
}

class PairCubit extends Cubit<PairState> {
  PairCubit({required PairWithTv pairWithTv, required this.tv})
    : _pairWithTv = pairWithTv,
      super(const PairState());

  final PairWithTv _pairWithTv;
  final DiscoveredTv tv;

  Future<void> submit(String otp) async {
    if (state.status == PairStatus.submitting) return;
    emit(PairState(status: PairStatus.submitting, attempt: state.attempt));
    final result = await _pairWithTv(PairParams(tv: tv, otp: otp));
    switch (result) {
      case Ok(:final value):
        emit(PairState(status: PairStatus.success, session: value));
      case Err(:final failure):
        emit(
          PairState(
            status: PairStatus.failure,
            message: failure.message,
            attempt: state.attempt + 1,
          ),
        );
    }
  }
}
