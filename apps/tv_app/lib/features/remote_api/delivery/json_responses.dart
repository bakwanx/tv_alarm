import 'dart:convert';

import 'package:shared/shared.dart';
import 'package:shelf/shelf.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

Response jsonOk(Object? body, {int status = 200}) =>
    Response(status, body: jsonEncode(body), headers: _jsonHeaders);

Response jsonError(int status, String code, String message) => Response(
  status,
  body: jsonEncode(ApiError(code: code, message: message).toJson()),
  headers: _jsonHeaders,
);

Response failureResponse(Failure failure) => switch (failure) {
  ValidationFailure() => jsonError(
    400,
    ApiErrorCode.badRequest,
    failure.message,
  ),
  NotFoundFailure() => jsonError(404, ApiErrorCode.notFound, failure.message),
  UnauthorizedFailure() => jsonError(
    401,
    ApiErrorCode.unauthorized,
    failure.message,
  ),
  PairingFailure(:final code) => jsonError(
    code == ApiErrorCode.tooManyAttempts ? 429 : 403,
    code ?? ApiErrorCode.invalidOtp,
    failure.message,
  ),
  _ => jsonError(500, ApiErrorCode.internal, failure.message),
};

Response resultResponse<T>(
  Result<T> result,
  Object? Function(T value) toJson, {
  int status = 200,
}) => switch (result) {
  Ok<T>(:final value) => jsonOk(toJson(value), status: status),
  Err<T>(:final failure) => failureResponse(failure),
};

/// Reads a JSON object body; throws [FormatException] for anything else.
Future<Map<String, Object?>> readJsonObject(Request request) async {
  final body = await request.readAsString();
  if (body.trim().isEmpty) return const {};
  final decoded = jsonDecode(body);
  if (decoded is! Map) {
    throw const FormatException('Expected a JSON object.');
  }
  return decoded.cast<String, Object?>();
}
