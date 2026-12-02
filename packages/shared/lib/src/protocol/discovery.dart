import 'dart:convert';

import 'protocol.dart';

/// UDP discovery: the remote broadcasts [DiscoveryProtocol.request] to
/// [WakelistProtocol.discoveryPort]; every TV answers (unicast) with a JSON
/// encoded [DiscoveryAnnouncement].
abstract final class DiscoveryProtocol {
  static const String request = 'WAKELIST_DISCOVER_V1';
  static const String announcementType = 'wakelist_tv';
}

class DiscoveryAnnouncement {
  const DiscoveryAnnouncement({
    required this.id,
    required this.name,
    required this.port,
    this.apiVersion = WakelistProtocol.apiVersion,
  });

  final String id;
  final String name;
  final int port;
  final int apiVersion;

  String encode() => jsonEncode({
    'type': DiscoveryProtocol.announcementType,
    'id': id,
    'name': name,
    'port': port,
    'apiVersion': apiVersion,
  });

  /// Returns null for anything that is not a valid announcement.
  static DiscoveryAnnouncement? tryDecode(String payload) {
    try {
      final json = jsonDecode(payload);
      if (json is! Map || json['type'] != DiscoveryProtocol.announcementType) {
        return null;
      }
      return DiscoveryAnnouncement(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Wakelist TV',
        port: (json['port'] as num?)?.toInt() ?? WakelistProtocol.httpPort,
        apiVersion: (json['apiVersion'] as num?)?.toInt() ?? 1,
      );
    } on Object {
      return null;
    }
  }
}
