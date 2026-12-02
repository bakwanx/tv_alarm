import 'package:equatable/equatable.dart';

/// A phone that has been paired with this TV through the OTP flow.
class PairedDevice extends Equatable {
  const PairedDevice({
    required this.id,
    required this.name,
    required this.pairedAt,
    required this.lastSeenAt,
  });

  final String id;
  final String name;
  final DateTime pairedAt;
  final DateTime lastSeenAt;

  @override
  List<Object?> get props => [id, name, pairedAt, lastSeenAt];
}
