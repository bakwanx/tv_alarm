import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared/shared.dart';

import 'api_exception.dart';
import 'session_holder.dart';

/// Thin JSON-over-HTTP client for the TV's LAN API.
class ApiClient {
  ApiClient(this._http, this._session);

  static const _timeout = Duration(seconds: 6);

  final http.Client _http;
  final SessionHolder _session;
  final _unauthorized = StreamController<void>.broadcast();

  /// Fires whenever the TV rejects our token (e.g. the phone was removed).
  Stream<void> get onUnauthorized => _unauthorized.stream;

  Future<Object?> get(String path) => _send('GET', path);

  Future<Object?> post(String path, [Object? body]) =>
      _send('POST', path, body: body);

  Future<Object?> put(String path, [Object? body]) =>
      _send('PUT', path, body: body);

  Future<Object?> delete(String path) => _send('DELETE', path);

  /// Unauthenticated request to an explicit TV address (before pairing).
  Future<Object?> sendTo(
    String host,
    int port,
    String method,
    String path, {
    Object? body,
  }) => _send(method, path, body: body, host: host, port: port, auth: false);

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    String? host,
    int? port,
    bool auth = true,
  }) async {
    final session = _session.current;
    final targetHost = host ?? session?.host;
    final targetPort = port ?? session?.port;
    if (targetHost == null || targetPort == null) {
      throw const ApiException(
        statusCode: 401,
        code: ApiErrorCode.unauthorized,
        message: 'Not connected to a TV.',
      );
    }

    final request =
        http.Request(
            method,
            Uri(scheme: 'http', host: targetHost, port: targetPort, path: path),
          )
          ..headers[HttpHeaders.acceptHeader] = 'application/json'
          ..headers[HttpHeaders.contentTypeHeader] =
              'application/json; charset=utf-8';
    if (auth && session != null) {
      request.headers[HttpHeaders.authorizationHeader] =
          'Bearer ${session.token}';
    }
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException catch (e) {
      throw NetworkException(e);
    } on SocketException catch (e) {
      throw NetworkException(e);
    } on http.ClientException catch (e) {
      throw NetworkException(e);
    }

    final text = utf8.decode(response.bodyBytes);
    Object? decoded;
    if (text.isNotEmpty) {
      try {
        decoded = jsonDecode(text);
      } on FormatException {
        decoded = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final error = ApiError.tryParse(decoded);
    if (auth && response.statusCode == 401) _unauthorized.add(null);
    throw ApiException(
      statusCode: response.statusCode,
      code: error?.code ?? ApiErrorCode.internal,
      message: error?.message ?? 'The TV returned an error.',
    );
  }
}
