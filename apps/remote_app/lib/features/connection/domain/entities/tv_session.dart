import 'package:equatable/equatable.dart';

/// A paired TV and the credentials to talk to it.
class TvSession extends Equatable {
  const TvSession({
    required this.tvId,
    required this.tvName,
    required this.host,
    required this.port,
    required this.token,
  });

  final String tvId;
  final String tvName;
  final String host;
  final int port;
  final String token;

  String get address => '$host:$port';

  TvSession copyWith({String? host, int? port, String? tvName}) => TvSession(
    tvId: tvId,
    tvName: tvName ?? this.tvName,
    host: host ?? this.host,
    port: port ?? this.port,
    token: token,
  );

  Map<String, Object?> toJson() => {
    'tvId': tvId,
    'tvName': tvName,
    'host': host,
    'port': port,
    'token': token,
  };

  factory TvSession.fromJson(Map<String, Object?> json) => TvSession(
    tvId: json['tvId'] as String,
    tvName: json['tvName'] as String,
    host: json['host'] as String,
    port: (json['port'] as num).toInt(),
    token: json['token'] as String,
  );

  @override
  List<Object?> get props => [tvId, tvName, host, port, token];
}
