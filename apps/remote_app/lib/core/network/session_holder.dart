import '../../features/connection/domain/entities/tv_session.dart';

/// In-memory copy of the active TV session used to address and authorize
/// API requests. Persisted by the connection feature.
class SessionHolder {
  TvSession? current;
}
