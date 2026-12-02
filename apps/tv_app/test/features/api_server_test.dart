import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';
import 'package:tv_app/core/device/tv_identity.dart';
import 'package:tv_app/features/alarm_engine/domain/services/alarm_engine.dart';
import 'package:tv_app/features/alarm_engine/domain/usecases/get_tv_status.dart';
import 'package:tv_app/features/alarm_engine/domain/usecases/ringing_usecases.dart';
import 'package:tv_app/features/alarms/domain/usecases/create_alarm.dart';
import 'package:tv_app/features/alarms/domain/usecases/delete_alarm.dart';
import 'package:tv_app/features/alarms/domain/usecases/get_alarms.dart';
import 'package:tv_app/features/alarms/domain/usecases/update_alarm.dart';
import 'package:tv_app/features/pairing/data/repositories/pairing_repository_impl.dart';
import 'package:tv_app/features/pairing/domain/usecases/authenticate_device.dart';
import 'package:tv_app/features/pairing/domain/usecases/pair_device.dart';
import 'package:tv_app/features/pairing/domain/usecases/paired_devices.dart';
import 'package:tv_app/features/playlist/domain/usecases/add_playlist_item.dart';
import 'package:tv_app/features/playlist/domain/usecases/get_playlist.dart';
import 'package:tv_app/features/playlist/domain/usecases/remove_playlist_item.dart';
import 'package:tv_app/features/playlist/domain/usecases/reorder_playlist.dart';
import 'package:tv_app/features/remote_api/delivery/api_server.dart';

import '../helpers/fakes.dart';

/// Drives the real HTTP server end to end, as the phone would.
void main() {
  late ApiServer server;
  late PairingRepositoryImpl pairing;
  late AlarmEngine engine;
  final client = HttpClient();

  setUp(() async {
    final alarms = InMemoryAlarmRepository();
    final playlist = InMemoryPlaylistRepository();
    pairing = PairingRepositoryImpl(FakePairedDeviceStore());
    engine = AlarmEngine(
      alarmRepository: alarms,
      scheduler: FakeAlarmScheduler(),
    );
    server = ApiServer(
      identity: const TvIdentity(id: 'tv-1', name: 'Living Room TV'),
      pairDevice: PairDevice(pairing),
      authenticateDevice: AuthenticateDevice(pairing),
      revokeDevice: RevokeDevice(pairing),
      getAlarms: GetAlarms(alarms),
      createAlarm: CreateAlarm(alarms),
      updateAlarm: UpdateAlarm(alarms),
      deleteAlarm: DeleteAlarm(alarms),
      getPlaylist: GetPlaylist(playlist),
      addPlaylistItem: AddPlaylistItem(playlist),
      removePlaylistItem: RemovePlaylistItem(playlist),
      reorderPlaylist: ReorderPlaylist(playlist),
      getTvStatus: GetTvStatus(engine, playlist),
      triggerTestAlarm: TriggerTestAlarm(engine),
      stopRinging: StopRinging(engine),
      snoozeRinging: SnoozeRinging(engine),
    );
    await server.start(port: 0);
  });

  tearDown(() async {
    await server.stop();
    await engine.dispose();
  });

  Future<(int, Object?)> call(
    String method,
    String path, {
    Object? body,
    String? token,
  }) async {
    final request = await client.open(
      method,
      InternetAddress.loopbackIPv4.address,
      server.port!,
      path,
    );
    if (token != null) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    return (response.statusCode, text.isEmpty ? null : jsonDecode(text));
  }

  Future<String> pairPhone() async {
    final code = pairing.openPairingWindow().code;
    final (status, json) = await call(
      'POST',
      ApiRoutes.pair,
      body: PairRequest(
        otp: code,
        deviceId: 'p1',
        deviceName: 'Phone',
      ).toJson(),
    );
    expect(status, 200);
    return PairResponse.fromJson((json! as Map).cast()).token;
  }

  test('info is public, everything else needs a token', () async {
    final (infoStatus, info) = await call('GET', ApiRoutes.info);
    expect(infoStatus, 200);
    expect((info! as Map)['name'], 'Living Room TV');

    final (status, error) = await call('GET', ApiRoutes.alarms);
    expect(status, 401);
    expect(ApiError.tryParse(error)?.code, ApiErrorCode.unauthorized);

    final (badTokenStatus, _) = await call(
      'GET',
      ApiRoutes.alarms,
      token: 'nope',
    );
    expect(badTokenStatus, 401);
  });

  test('pairing needs the code shown on the TV', () async {
    final (closed, closedError) = await call(
      'POST',
      ApiRoutes.pair,
      body: {'otp': '12345', 'deviceId': 'p1', 'deviceName': 'Phone'},
    );
    expect(closed, 403);
    expect(ApiError.tryParse(closedError)?.code, ApiErrorCode.pairingClosed);
  });

  test('a paired phone manages alarms and the playlist', () async {
    final token = await pairPhone();

    final (created, alarmJson) = await call(
      'POST',
      ApiRoutes.alarms,
      token: token,
      body: {
        'hour': 6,
        'minute': 30,
        'days': [1, 2, 3, 4, 5],
        'label': 'Work',
      },
    );
    expect(created, 201);
    final alarm = Alarm.fromJson((alarmJson! as Map).cast());
    expect(alarm.id, isNotEmpty);
    expect(alarm.days, Weekday.workdays);

    final (updated, _) = await call(
      'PUT',
      ApiRoutes.alarm(alarm.id),
      token: token,
      body: alarm.copyWith(enabled: false).toJson(),
    );
    expect(updated, 200);

    final (invalid, _) = await call(
      'POST',
      ApiRoutes.alarms,
      token: token,
      body: {'hour': 25, 'minute': 0},
    );
    expect(invalid, 400);

    final (added, _) = await call(
      'POST',
      ApiRoutes.playlist,
      token: token,
      body: {'videoId': 'https://youtu.be/dQw4w9WgXcQ', 'title': 'Song'},
    );
    expect(added, 201);

    final (duplicate, _) = await call(
      'POST',
      ApiRoutes.playlist,
      token: token,
      body: {'videoId': 'dQw4w9WgXcQ'},
    );
    expect(duplicate, 400);

    final (_, list) = await call('GET', ApiRoutes.playlist, token: token);
    expect(((list! as Map)['items'] as List), hasLength(1));
  });

  test('test alarm can be started and stopped remotely', () async {
    final token = await pairPhone();

    await call('POST', ApiRoutes.ringingTest, token: token);
    final (_, ringing) = await call('GET', ApiRoutes.status, token: token);
    expect(TvStatus.fromJson((ringing! as Map).cast()).isRinging, isTrue);

    final (_, stopped) = await call(
      'POST',
      ApiRoutes.ringingStop,
      token: token,
    );
    expect((stopped! as Map)['stopped'], isTrue);
    expect(engine.ringing, isNull);
  });

  test('unpair revokes the token', () async {
    final token = await pairPhone();
    final (status, _) = await call('POST', ApiRoutes.unpair, token: token);
    expect(status, 200);
    final (after, _) = await call('GET', ApiRoutes.alarms, token: token);
    expect(after, 401);
  });
}
