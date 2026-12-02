import 'package:shared/shared.dart';

import '../entities/discovered_tv.dart';
import '../entities/tv_session.dart';

abstract interface class ConnectionRepository {
  /// Broadcasts on the LAN and emits each TV that answers, then completes.
  Stream<DiscoveredTv> discover();

  /// Looks up a TV at a manually entered address.
  Future<Result<DiscoveredTv>> probe(String host, int port);

  Future<Result<TvSession>> pair(DiscoveredTv tv, String otp);

  /// The saved session, also making it the active one.
  Future<TvSession?> restoreSession();

  /// Revokes this phone on the TV (best effort) and forgets the session.
  Future<void> disconnect({bool notifyTv = true});

  /// Fires when the TV rejects this phone's token.
  Stream<void> get onSessionRevoked;
}
