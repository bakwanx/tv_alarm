import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared/shared.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

import '../../../core/device/tv_identity.dart';
import '../../alarm_engine/domain/usecases/get_tv_status.dart';
import '../../alarm_engine/domain/usecases/ringing_usecases.dart';
import '../../alarms/domain/usecases/create_alarm.dart';
import '../../alarms/domain/usecases/delete_alarm.dart';
import '../../alarms/domain/usecases/get_alarms.dart';
import '../../alarms/domain/usecases/update_alarm.dart';
import '../../pairing/domain/entities/paired_device.dart';
import '../../pairing/domain/usecases/authenticate_device.dart';
import '../../pairing/domain/usecases/pair_device.dart';
import '../../pairing/domain/usecases/paired_devices.dart';
import '../../playlist/domain/usecases/add_playlist_item.dart';
import '../../playlist/domain/usecases/get_playlist.dart';
import '../../playlist/domain/usecases/remove_playlist_item.dart';
import '../../playlist/domain/usecases/reorder_playlist.dart';
import 'json_responses.dart';

/// The LAN HTTP API the Wakelist Remote talks to (see [ApiRoutes]).
///
/// This is a delivery mechanism, like a UI: it only parses requests, calls
/// use cases and serializes results.
class ApiServer {
  ApiServer({
    required this.identity,
    required this.pairDevice,
    required this.authenticateDevice,
    required this.revokeDevice,
    required this.getAlarms,
    required this.createAlarm,
    required this.updateAlarm,
    required this.deleteAlarm,
    required this.getPlaylist,
    required this.addPlaylistItem,
    required this.removePlaylistItem,
    required this.reorderPlaylist,
    required this.getTvStatus,
    required this.triggerTestAlarm,
    required this.stopRinging,
    required this.snoozeRinging,
  });

  final TvIdentity identity;
  final PairDevice pairDevice;
  final AuthenticateDevice authenticateDevice;
  final RevokeDevice revokeDevice;
  final GetAlarms getAlarms;
  final CreateAlarm createAlarm;
  final UpdateAlarm updateAlarm;
  final DeleteAlarm deleteAlarm;
  final GetPlaylist getPlaylist;
  final AddPlaylistItem addPlaylistItem;
  final RemovePlaylistItem removePlaylistItem;
  final ReorderPlaylist reorderPlaylist;
  final GetTvStatus getTvStatus;
  final TriggerTestAlarm triggerTestAlarm;
  final StopRinging stopRinging;
  final SnoozeRinging snoozeRinging;

  static const _deviceKey = 'wakelist.device';
  static const _publicPaths = {ApiRoutes.info, ApiRoutes.pair};

  HttpServer? _server;

  bool get isRunning => _server != null;
  int? get port => _server?.port;

  Future<void> start({int port = WakelistProtocol.httpPort}) async {
    if (_server != null) return;
    final handler = const Pipeline()
        .addMiddleware(_errorHandling())
        .addMiddleware(_authentication())
        .addHandler(_buildRouter().call);
    _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);
    debugPrint('Wakelist API listening on port ${_server!.port}');
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Router _buildRouter() {
    final router = Router(
      notFoundHandler: (_) =>
          jsonError(404, ApiErrorCode.notFound, 'Unknown route.'),
    );
    router
      ..get(ApiRoutes.info, _info)
      ..post(ApiRoutes.pair, _pair)
      ..post(ApiRoutes.unpair, _unpair)
      ..get(ApiRoutes.status, _status)
      ..get(ApiRoutes.alarms, _listAlarms)
      ..post(ApiRoutes.alarms, _createAlarm)
      ..put('${ApiRoutes.alarms}/<id>', _updateAlarm)
      ..delete('${ApiRoutes.alarms}/<id>', _deleteAlarm)
      ..get(ApiRoutes.playlist, _listPlaylist)
      ..post(ApiRoutes.playlist, _addPlaylistItem)
      ..put(ApiRoutes.playlistOrder, _reorderPlaylist)
      ..delete('${ApiRoutes.playlist}/<id>', _removePlaylistItem)
      ..post(ApiRoutes.ringingTest, _testAlarm)
      ..post(ApiRoutes.ringingStop, _stopAlarm)
      ..post(ApiRoutes.ringingSnooze, _snoozeAlarm);
    return router;
  }

  // ---- Middleware ---------------------------------------------------------

  Middleware _errorHandling() =>
      (inner) => (request) async {
        try {
          return await inner(request);
        } on FormatException catch (e) {
          return jsonError(400, ApiErrorCode.badRequest, e.message);
        } on TypeError {
          return jsonError(400, ApiErrorCode.badRequest, 'Malformed request.');
        } on Object catch (e, s) {
          debugPrint('API error: $e\n$s');
          return jsonError(500, ApiErrorCode.internal, 'Internal error.');
        }
      };

  Middleware _authentication() =>
      (inner) => (request) async {
        final path = '/${request.url.path}';
        if (_publicPaths.contains(path)) return inner(request);

        final header = request.headers[HttpHeaders.authorizationHeader] ?? '';
        final token = header.startsWith('Bearer ')
            ? header.substring(7).trim()
            : '';
        if (token.isEmpty) {
          return jsonError(
            401,
            ApiErrorCode.unauthorized,
            'Pair this phone first.',
          );
        }
        final result = await authenticateDevice(token);
        return switch (result) {
          Ok(:final value) => inner(
            request.change(context: {_deviceKey: value}),
          ),
          Err(:final failure) => failureResponse(failure),
        };
      };

  // ---- Handlers -----------------------------------------------------------

  Response _info(Request request) => jsonOk(identity.toInfo().toJson());

  Future<Response> _pair(Request request) async {
    final pairRequest = PairRequest.fromJson(await readJsonObject(request));
    final result = await pairDevice(pairRequest);
    return resultResponse(
      result,
      (grant) =>
          PairResponse(token: grant.token, tv: identity.toInfo()).toJson(),
    );
  }

  Future<Response> _unpair(Request request) async {
    final device = request.context[_deviceKey]! as PairedDevice;
    return resultResponse(await revokeDevice(device.id), (_) => {'ok': true});
  }

  Future<Response> _status(Request request) async =>
      resultResponse(await getTvStatus(), (status) => status.toJson());

  Future<Response> _listAlarms(Request request) async => resultResponse(
    await getAlarms(),
    (alarms) => {'alarms': alarms.map((a) => a.toJson()).toList()},
  );

  Future<Response> _createAlarm(Request request) async {
    final json = await readJsonObject(request);
    final draft = Alarm.fromJson({...json, 'id': 'new'});
    return resultResponse(
      await createAlarm(draft),
      (alarm) => alarm.toJson(),
      status: 201,
    );
  }

  Future<Response> _updateAlarm(Request request, String id) async {
    final json = await readJsonObject(request);
    final alarm = Alarm.fromJson({...json, 'id': id});
    return resultResponse(await updateAlarm(alarm), (a) => a.toJson());
  }

  Future<Response> _deleteAlarm(Request request, String id) async =>
      resultResponse(await deleteAlarm(id), (_) => {'ok': true});

  Future<Response> _listPlaylist(Request request) async => resultResponse(
    await getPlaylist(),
    (items) => {'items': items.map((i) => i.toJson()).toList()},
  );

  Future<Response> _addPlaylistItem(Request request) async {
    final json = await readJsonObject(request);
    final params = AddPlaylistItemParams(
      videoIdOrUrl: (json['videoId'] ?? json['url'] ?? '').toString(),
      title: json['title']?.toString() ?? '',
      author: json['author']?.toString() ?? '',
    );
    return resultResponse(
      await addPlaylistItem(params),
      (item) => item.toJson(),
      status: 201,
    );
  }

  Future<Response> _removePlaylistItem(Request request, String id) async =>
      resultResponse(await removePlaylistItem(id), (_) => {'ok': true});

  Future<Response> _reorderPlaylist(Request request) async {
    final json = await readJsonObject(request);
    final ids = (json['ids'] as List<Object?>)
        .map((e) => e.toString())
        .toList();
    return resultResponse(
      await reorderPlaylist(ids),
      (items) => {'items': items.map((i) => i.toJson()).toList()},
    );
  }

  Future<Response> _testAlarm(Request request) async {
    final json = await readJsonObject(request);
    final delaySeconds = (json['delaySeconds'] as num?)?.toInt();
    final scheduled = triggerTestAlarm(
      delay: delaySeconds == null ? null : Duration(seconds: delaySeconds),
    );
    return jsonOk({'ok': true, 'scheduled': scheduled?.toJson()});
  }

  Response _stopAlarm(Request request) => jsonOk({'stopped': stopRinging()});

  Future<Response> _snoozeAlarm(Request request) async {
    final json = await readJsonObject(request);
    final minutes = (json['minutes'] as num?)?.toInt() ?? 10;
    return resultResponse(
      snoozeRinging(Duration(minutes: minutes)),
      (upcoming) => upcoming.toJson(),
    );
  }
}
