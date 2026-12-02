import 'paired_device.dart';

/// Result of a successful pairing: the device and its secret token.
class PairingGrant {
  const PairingGrant({required this.device, required this.token});

  final PairedDevice device;
  final String token;
}
