import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared/shared.dart';

import '../../../core/device/tv_identity.dart';
import '../../../core/platform/tv_platform.dart';

/// Answers UDP discovery broadcasts from the remote so the phone can list
/// TVs on the network without typing an IP address.
class DiscoveryResponder {
  DiscoveryResponder({
    required TvIdentity identity,
    required TvPlatform platform,
  }) : _identity = identity,
       _platform = platform;

  final TvIdentity _identity;
  final TvPlatform _platform;
  RawDatagramSocket? _socket;

  Future<void> start({required int httpPort}) async {
    if (_socket != null) return;
    // Some Android TVs drop broadcast packets unless a multicast lock is held.
    await _platform.acquireMulticastLock();
    final socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      WakelistProtocol.discoveryPort,
      reuseAddress: true,
    );
    socket.broadcastEnabled = true;
    final reply = utf8.encode(
      DiscoveryAnnouncement(
        id: _identity.id,
        name: _identity.name,
        port: httpPort,
      ).encode(),
    );

    socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      Datagram? datagram;
      while ((datagram = socket.receive()) != null) {
        final message = utf8.decode(datagram!.data, allowMalformed: true);
        if (message.trim() == DiscoveryProtocol.request) {
          socket.send(reply, datagram.address, datagram.port);
        }
      }
    }, onError: (Object e) => debugPrint('Discovery error: $e'));
    _socket = socket;
  }

  Future<void> stop() async {
    _socket?.close();
    _socket = null;
    await _platform.releaseMulticastLock();
  }
}
