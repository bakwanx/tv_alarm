import 'package:equatable/equatable.dart';

/// The pairing code currently displayed on the TV.
class OtpSession extends Equatable {
  const OtpSession({
    required this.code,
    required this.issuedAt,
    required this.expiresAt,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  final String code;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final int failedAttempts;

  /// Set after too many wrong guesses; pairing is refused until then.
  final DateTime? lockedUntil;

  bool isExpired(DateTime now) => !now.isBefore(expiresAt);

  bool isLocked(DateTime now) =>
      lockedUntil != null && now.isBefore(lockedUntil!);

  OtpSession copyWith({int? failedAttempts}) => OtpSession(
    code: code,
    issuedAt: issuedAt,
    expiresAt: expiresAt,
    failedAttempts: failedAttempts ?? this.failedAttempts,
    lockedUntil: lockedUntil,
  );

  @override
  List<Object?> get props => [
    code,
    issuedAt,
    expiresAt,
    failedAttempts,
    lockedUntil,
  ];
}
