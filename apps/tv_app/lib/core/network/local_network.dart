import 'dart:io';

/// Lists the IPv4 addresses the TV can be reached on (Wi-Fi or Ethernet).
abstract final class LocalNetwork {
  static Future<List<String>> ipv4Addresses() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      final addresses = [
        for (final interface in interfaces)
          for (final address in interface.addresses)
            if (!address.isLinkLocal) address.address,
      ];
      // Private LAN ranges first; they are what the phone can reach.
      addresses.sort((a, b) => _rank(a).compareTo(_rank(b)));
      return addresses;
    } on SocketException {
      return const [];
    }
  }

  static int _rank(String ip) {
    if (ip.startsWith('192.168.')) return 0;
    if (ip.startsWith('10.')) return 1;
    if (ip.startsWith('172.')) return 2;
    return 3;
  }
}
