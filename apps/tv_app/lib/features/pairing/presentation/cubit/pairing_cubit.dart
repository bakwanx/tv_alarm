import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/otp_session.dart';
import '../../domain/entities/paired_device.dart';
import '../../domain/usecases/open_pairing_window.dart';

enum PairingStatus { waiting, paired, timedOut }

class PairingState extends Equatable {
  const PairingState({
    required this.now,
    this.session,
    this.status = PairingStatus.waiting,
    this.pairedDevice,
  });

  final DateTime now;
  final OtpSession? session;
  final PairingStatus status;
  final PairedDevice? pairedDevice;

  bool get isLocked => session?.isLocked(now) ?? false;

  /// 1.0 when the code was just issued, 0.0 when it expires.
  double get remainingFraction {
    final session = this.session;
    if (session == null) return 0;
    final total = session.expiresAt.difference(session.issuedAt).inMilliseconds;
    final left = session.expiresAt.difference(now).inMilliseconds;
    return total <= 0 ? 0 : (left / total).clamp(0, 1);
  }

  Duration get remaining {
    final session = this.session;
    if (session == null) return Duration.zero;
    final left = session.expiresAt.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  PairingState copyWith({
    DateTime? now,
    OtpSession? session,
    PairingStatus? status,
    PairedDevice? pairedDevice,
  }) => PairingState(
    now: now ?? this.now,
    session: session ?? this.session,
    status: status ?? this.status,
    pairedDevice: pairedDevice ?? this.pairedDevice,
  );

  @override
  List<Object?> get props => [now, session, status, pairedDevice];
}

/// Opens the pairing window while the pairing screen is visible, rotates
/// the code when it expires and closes everything when the screen closes.
class PairingCubit extends Cubit<PairingState> {
  PairingCubit({
    required OpenPairingWindow openPairingWindow,
    required ClosePairingWindow closePairingWindow,
    required WatchOtpSession watchOtpSession,
    required WatchDevicePaired watchDevicePaired,
  }) : _open = openPairingWindow,
       _close = closePairingWindow,
       _watchOtpSession = watchOtpSession,
       _watchDevicePaired = watchDevicePaired,
       super(PairingState(now: DateTime.now()));

  /// The pairing screen closes itself when nobody uses it.
  static const idleTimeout = Duration(minutes: 5);

  final OpenPairingWindow _open;
  final ClosePairingWindow _close;
  final WatchOtpSession _watchOtpSession;
  final WatchDevicePaired _watchDevicePaired;

  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _ticker;
  late DateTime _openedAt;

  void start() {
    _openedAt = DateTime.now();
    _subscriptions
      ..add(
        _watchOtpSession().listen((session) {
          if (session != null) emit(state.copyWith(session: session));
        }),
      )
      ..add(
        _watchDevicePaired().listen(
          (device) => emit(
            state.copyWith(status: PairingStatus.paired, pairedDevice: device),
          ),
        ),
      );
    _open();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final now = DateTime.now();
    if (now.difference(_openedAt) > idleTimeout &&
        state.status == PairingStatus.waiting) {
      emit(state.copyWith(now: now, status: PairingStatus.timedOut));
      return;
    }
    final session = state.session;
    if (session != null && session.isExpired(now)) _open();
    emit(state.copyWith(now: now));
  }

  @override
  Future<void> close() async {
    _ticker?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _close();
    return super.close();
  }
}
