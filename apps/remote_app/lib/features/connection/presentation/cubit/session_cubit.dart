import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/tv_session.dart';
import '../../domain/usecases/connection_usecases.dart';

sealed class SessionState extends Equatable {
  const SessionState();

  @override
  List<Object?> get props => [];
}

final class SessionLoading extends SessionState {
  const SessionLoading();
}

final class SessionDisconnected extends SessionState {
  const SessionDisconnected({this.message});

  /// Why the phone was disconnected, if it was not the user's choice.
  final String? message;

  @override
  List<Object?> get props => [message];
}

final class SessionConnected extends SessionState {
  const SessionConnected(this.session);

  final TvSession session;

  @override
  List<Object?> get props => [session];
}

/// App-wide connection state; drives which screen tree is shown.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required RestoreSession restoreSession,
    required Disconnect disconnect,
    required WatchSessionRevoked watchSessionRevoked,
  }) : _restoreSession = restoreSession,
       _disconnect = disconnect,
       super(const SessionLoading()) {
    _revokedSub = watchSessionRevoked().listen((_) => _onRevoked());
  }

  final RestoreSession _restoreSession;
  final Disconnect _disconnect;
  late final StreamSubscription<void> _revokedSub;

  Future<void> restore() async {
    final session = await _restoreSession();
    emit(
      session == null ? const SessionDisconnected() : SessionConnected(session),
    );
  }

  void connected(TvSession session) => emit(SessionConnected(session));

  Future<void> disconnect() async {
    await _disconnect();
    emit(const SessionDisconnected());
  }

  Future<void> _onRevoked() async {
    if (state is! SessionConnected) return;
    await _disconnect(notifyTv: false);
    emit(
      const SessionDisconnected(
        message: 'The TV removed this phone. Pair again to continue.',
      ),
    );
  }

  @override
  Future<void> close() async {
    await _revokedSub.cancel();
    return super.close();
  }
}
