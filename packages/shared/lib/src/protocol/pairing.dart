import '../entities/tv_info.dart';

/// Sent by the remote with the code shown on the TV.
class PairRequest {
  const PairRequest({
    required this.otp,
    required this.deviceId,
    required this.deviceName,
  });

  final String otp;
  final String deviceId;
  final String deviceName;

  Map<String, Object?> toJson() => {
    'otp': otp,
    'deviceId': deviceId,
    'deviceName': deviceName,
  };

  factory PairRequest.fromJson(Map<String, Object?> json) => PairRequest(
    otp: (json['otp'] as String? ?? '').trim(),
    deviceId: (json['deviceId'] as String? ?? '').trim(),
    deviceName: (json['deviceName'] as String? ?? '').trim(),
  );
}

/// Returned by the TV after a successful pairing. [token] authenticates all
/// further requests and must be kept secret.
class PairResponse {
  const PairResponse({required this.token, required this.tv});

  final String token;
  final TvInfo tv;

  Map<String, Object?> toJson() => {'token': token, 'tv': tv.toJson()};

  factory PairResponse.fromJson(Map<String, Object?> json) => PairResponse(
    token: json['token'] as String,
    tv: TvInfo.fromJson(json['tv'] as Map<String, Object?>),
  );
}
