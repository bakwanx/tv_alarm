import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../domain/entities/discovered_tv.dart';
import '../../domain/usecases/connection_usecases.dart';

class DiscoveryState extends Equatable {
  const DiscoveryState({
    this.tvs = const [],
    this.scanning = false,
    this.lookingUp = false,
    this.error,
  });

  final List<DiscoveredTv> tvs;
  final bool scanning;
  final bool lookingUp;
  final String? error;

  DiscoveryState copyWith({
    List<DiscoveredTv>? tvs,
    bool? scanning,
    bool? lookingUp,
    String? Function()? error,
  }) => DiscoveryState(
    tvs: tvs ?? this.tvs,
    scanning: scanning ?? this.scanning,
    lookingUp: lookingUp ?? this.lookingUp,
    error: error == null ? this.error : error(),
  );

  @override
  List<Object?> get props => [tvs, scanning, lookingUp, error];
}

class DiscoveryCubit extends Cubit<DiscoveryState> {
  DiscoveryCubit({
    required DiscoverTvs discoverTvs,
    required FindTvByAddress findTvByAddress,
  }) : _discoverTvs = discoverTvs,
       _findTvByAddress = findTvByAddress,
       super(const DiscoveryState());

  final DiscoverTvs _discoverTvs;
  final FindTvByAddress _findTvByAddress;
  StreamSubscription<DiscoveredTv>? _scan;

  void scan() {
    _scan?.cancel();
    emit(state.copyWith(tvs: const [], scanning: true, error: () => null));
    _scan = _discoverTvs().listen(
      (tv) => emit(state.copyWith(tvs: [...state.tvs, tv])),
      onError: (Object _) => emit(
        state.copyWith(
          scanning: false,
          error: () => 'Could not search the network. Is Wi-Fi on?',
        ),
      ),
      onDone: () => emit(state.copyWith(scanning: false)),
    );
  }

  /// Returns the TV at [address], or null (with [DiscoveryState.error] set).
  Future<DiscoveredTv?> findByAddress(String address) async {
    emit(state.copyWith(lookingUp: true, error: () => null));
    final result = await _findTvByAddress(address);
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(lookingUp: false));
        return value;
      case Err(:final failure):
        emit(
          state.copyWith(
            lookingUp: false,
            error: () => failure is NetworkFailure
                ? 'No Wakelist TV answered at that address.'
                : failure.message,
          ),
        );
        return null;
    }
  }

  @override
  Future<void> close() async {
    await _scan?.cancel();
    return super.close();
  }
}
