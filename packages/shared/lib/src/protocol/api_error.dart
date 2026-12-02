/// Machine readable error codes returned by the TV in
/// `{"error": {"code": "...", "message": "..."}}`.
abstract final class ApiErrorCode {
  static const String badRequest = 'bad_request';
  static const String unauthorized = 'unauthorized';
  static const String notFound = 'not_found';
  static const String invalidOtp = 'invalid_otp';
  static const String pairingClosed = 'pairing_closed';
  static const String tooManyAttempts = 'too_many_attempts';
  static const String conflict = 'conflict';
  static const String internal = 'internal';
}

class ApiError {
  const ApiError({required this.code, required this.message});

  final String code;
  final String message;

  Map<String, Object?> toJson() => {
    'error': {'code': code, 'message': message},
  };

  static ApiError? tryParse(Object? json) {
    if (json is! Map) return null;
    final error = json['error'];
    if (error is! Map) return null;
    return ApiError(
      code: error['code']?.toString() ?? ApiErrorCode.internal,
      message: error['message']?.toString() ?? 'Unknown error',
    );
  }
}
