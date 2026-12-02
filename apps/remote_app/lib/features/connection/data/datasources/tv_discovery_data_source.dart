import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared/shared.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/discovered_tv.dart';

/// Finds TVs with a UDP broadcast (see [DiscoveryProtocol]).
class TvDiscoveryDataSource {
  static const _listenFor = Duration(seconds: 4);
  static const _rounds = 3;

  Stream<DiscoveredTv> discover() {
    late final StreamController<DiscoveredTv> controller;
    RawDatagramSocket? socket;
    Timer? stopTimer;

    void finish() {
      stopTimer?.cancel();
      socket?.close();
      socket = null;
      if (!controller.isClosed) controller.close();
    }

    Future<void> run() async {
      final udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket = udp..broadcastEnabled = true;
      final seen = <String>{};
      udp.listen((event) {
        if (event != RawSocketEvent.read) return;
        Datagram? datagram;
        while ((datagram = udp.receive()) != null) {
          final announcement = DiscoveryAnnouncement.tryDecode(
            utf8.decode(datagram!.data, allowMalformed: true),
          );
          if (announcement != null &&
              seen.add(announcement.id) &&
              !controller.isClosed) {
            controller.add(
              DiscoveredTv(
                id: announcement.id,
                name: announcement.name,
                host: datagram.address.address,
                port: announcement.port,
              ),
            );
          }
        }
      });

      final payload = utf8.encode(DiscoveryProtocol.request);
      final targets = await _broadcastTargets();
      for (var round = 0; round < _rounds && socket != null; round++) {
        for (final target in targets) {
          try {
            udp.send(payload, target, WakelistProtocol.discoveryPort);
          } on SocketException {
            // Some networks reject the limited broadcast; others still work.
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }
    }

    controller = StreamController<DiscoveredTv>(
      onListen: () {
        stopTimer = Timer(_listenFor, finish);
        run().catchError((Object e) {
          if (!controller.isClosed) controller.addError(NetworkException(e));
          finish();
        });
      },
      onCancel: finish,
    );
    return controller.stream;
  }

  /// 255.255.255.255 plus each interface's /24 broadcast address, which
  /// some routers forward when they drop the limited broadcast.
  Future<List<InternetAddress>> _broadcastTargets() async {
    final targets = <String>{'255.255.255.255'};
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      for (final interface in interfaces) {
        for (final address in interface.addresses) {
          final parts = address.address.split('.');
          if (parts.length == 4 && !address.isLoopback) {
            targets.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
          }
        }
      }
    } on SocketException {
      // Fall back to the limited broadcast only.
    }
    return targets.map(InternetAddress.new).toList();
  }
}
