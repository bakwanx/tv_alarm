import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../../core/network/local_network.dart';
import '../../delivery/api_server.dart';
import '../../delivery/discovery_responder.dart';

enum ServerStatus { starting, running, failed }

class ServerState extends Equatable {
  const ServerState({
    this.status = ServerStatus.starting,
    this.addresses = const [],
    this.port = WakelistProtocol.httpPort,
  });

  final ServerStatus status;
  final List<String> addresses;
  final int port;

  String? get primaryAddress => addresses.isEmpty ? null : addresses.first;

  ServerState copyWith({
    ServerStatus? status,
    List<String>? addresses,
    int? port,
  }) => ServerState(
    status: status ?? this.status,
    addresses: addresses ?? this.addresses,
    port: port ?? this.port,
  );

  @override
  List<Object?> get props => [status, addresses, port];
}

/// Keeps the LAN API and discovery responder running and tracks the TV's
/// current IP address (it can change when the router reassigns it).
class ServerCubit extends Cubit<ServerState> {
  ServerCubit({
    required ApiServer apiServer,
    required DiscoveryResponder discovery,
  }) : _apiServer = apiServer,
       _discovery = discovery,
       super(const ServerState());

  final ApiServer _apiServer;
  final DiscoveryResponder _discovery;
  Timer? _refreshTimer;
  Timer? _retryTimer;

  Future<void> start() async {
    _refreshTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshAddresses(),
    );
    await _refreshAddresses();
    try {
      await _apiServer.start();
      emit(
        state.copyWith(
          status: ServerStatus.running,
          port: _apiServer.port ?? WakelistProtocol.httpPort,
        ),
      );
    } on Object catch (e) {
      debugPrint('Could not start API server: $e');
      emit(state.copyWith(status: ServerStatus.failed));
      _retryTimer?.cancel();
      _retryTimer = Timer(const Duration(seconds: 5), start);
      return;
    }
    try {
      await _discovery.start(httpPort: state.port);
    } on Object catch (e) {
      // Discovery is a convenience; manual IP entry still works.
      debugPrint('Discovery unavailable: $e');
    }
  }

  Future<void> _refreshAddresses() async {
    final addresses = await LocalNetwork.ipv4Addresses();
    if (!isClosed && !listEquals(addresses, state.addresses)) {
      emit(state.copyWith(addresses: addresses));
    }
  }

  @override
  Future<void> close() async {
    _refreshTimer?.cancel();
    _retryTimer?.cancel();
    await _discovery.stop();
    await _apiServer.stop();
    return super.close();
  }
}
