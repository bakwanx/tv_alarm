import 'package:shared/shared.dart';

/// The TV answered with an error response.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  final int statusCode;
  final String code;
  final String message;

  @override
  String toString() => 'ApiException($statusCode, $code, $message)';
}

/// The TV could not be reached (offline, wrong IP, different network...).
class NetworkException implements Exception {
  const NetworkException(this.cause);

  final Object cause;

  @override
  String toString() => 'NetworkException($cause)';
}

/// Translates data-layer exceptions into domain [Failure]s.
Failure mapExceptionToFailure(Object error) {
  if (error is NetworkException) return const NetworkFailure();
  if (error is! ApiException) return const UnexpectedFailure();
  return switch (error.code) {
    ApiErrorCode.unauthorized => const UnauthorizedFailure(),
    ApiErrorCode.invalidOtp ||
    ApiErrorCode.pairingClosed ||
    ApiErrorCode.tooManyAttempts => PairingFailure(
      error.message,
      code: error.code,
    ),
    ApiErrorCode.notFound => NotFoundFailure(error.message),
    ApiErrorCode.badRequest => ValidationFailure(error.message),
    _ => UnexpectedFailure(error.message),
  };
}

/// Runs [action] and converts any exception into a failed [Result].
Future<Result<T>> guard<T>(Future<T> Function() action) async {
  try {
    return Result.ok(await action());
  } on Object catch (error) {
    return Result.err(mapExceptionToFailure(error));
  }
}
