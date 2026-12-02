import 'dart:async';

import 'package:shared/shared.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/session_holder.dart';
import '../../../../core/platform/remote_platform.dart';
import '../../domain/entities/discovered_tv.dart';
import '../../domain/entities/tv_session.dart';
import '../../domain/repositories/connection_repository.dart';
import '../datasources/connection_remote_data_source.dart';
import '../datasources/session_local_data_source.dart';
import '../datasources/tv_discovery_data_source.dart';

class ConnectionRepositoryImpl implements ConnectionRepository {
  ConnectionRepositoryImpl({
    required TvDiscoveryDataSource discovery,
    required ConnectionRemoteDataSource remote,
    required SessionLocalDataSource local,
    required SessionHolder sessionHolder,
    required ApiClient apiClient,
    required RemotePlatform platform,
  }) : _discovery = discovery,
       _remote = remote,
       _local = local,
       _sessionHolder = sessionHolder,
       _apiClient = apiClient,
       _platform = platform;

  final TvDiscoveryDataSource _discovery;
  final ConnectionRemoteDataSource _remote;
  final SessionLocalDataSource _local;
  final SessionHolder _sessionHolder;
  final ApiClient _apiClient;
  final RemotePlatform _platform;

  @override
  Stream<DiscoveredTv> discover() => _discovery.discover();

  @override
  Future<Result<DiscoveredTv>> probe(String host, int port) => guard(() async {
    final info = await _remote.getInfo(host, port);
    return DiscoveredTv(id: info.id, name: info.name, host: host, port: port);
  });

  @override
  Future<Result<TvSession>> pair(DiscoveredTv tv, String otp) =>
      guard(() async {
        final response = await _remote.pair(
          tv.host,
          tv.port,
          PairRequest(
            otp: otp,
            deviceId: await _local.deviceId(),
            deviceName: await _platform.deviceName(),
          ),
        );
        final session = TvSession(
          tvId: response.tv.id,
          tvName: response.tv.name,
          host: tv.host,
          port: tv.port,
          token: response.token,
        );
        await _local.write(session);
        _sessionHolder.current = session;
        return session;
      });

  @override
  Future<TvSession?> restoreSession() async {
    final session = await _local.read();
    _sessionHolder.current = session;
    // Don't block startup on the network; fix a changed IP in the background.
    if (session != null) unawaited(_refreshAddress(session));
    return session;
  }

  /// The TV's IP may change (DHCP). If the saved address is unreachable,
  /// look for the same TV id on the network and update the session.
  Future<void> _refreshAddress(TvSession session) async {
    try {
      await _remote.getInfo(session.host, session.port);
      return;
    } on Object {
      // Fall through to discovery.
    }
    try {
      await for (final tv in _discovery.discover()) {
        if (tv.id == session.tvId) {
          final updated = session.copyWith(host: tv.host, port: tv.port);
          await _local.write(updated);
          _sessionHolder.current = updated;
          return;
        }
      }
    } on Object {
      // Offline; keep the saved address and let requests report it.
    }
  }

  @override
  Future<void> disconnect({bool notifyTv = true}) async {
    if (notifyTv) {
      try {
        await _remote.unpair();
      } on Object {
        // Best effort: forget locally even if the TV is unreachable.
      }
    }
    await _local.clear();
    _sessionHolder.current = null;
  }

  @override
  Stream<void> get onSessionRevoked => _apiClient.onUnauthorized;
}
