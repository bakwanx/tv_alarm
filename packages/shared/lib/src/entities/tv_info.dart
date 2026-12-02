import 'package:equatable/equatable.dart';

/// Public identity of a Wakelist TV, returned before pairing.
class TvInfo extends Equatable {
  const TvInfo({
    required this.id,
    required this.name,
    required this.apiVersion,
    this.appVersion = '',
  });

  final String id;
  final String name;
  final int apiVersion;
  final String appVersion;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'apiVersion': apiVersion,
    'appVersion': appVersion,
  };

  factory TvInfo.fromJson(Map<String, Object?> json) => TvInfo(
    id: json['id'] as String,
    name: json['name'] as String? ?? 'Wakelist TV',
    apiVersion: (json['apiVersion'] as num?)?.toInt() ?? 1,
    appVersion: json['appVersion'] as String? ?? '',
  );

  @override
  List<Object?> get props => [id, name, apiVersion, appVersion];
}
