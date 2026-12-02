import 'package:equatable/equatable.dart';

/// A Wakelist TV found on the local network (or typed in manually).
class DiscoveredTv extends Equatable {
  const DiscoveredTv({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
  });

  final String id;
  final String name;
  final String host;
  final int port;

  String get address => '$host:$port';

  @override
  List<Object?> get props => [id, name, host, port];
}
