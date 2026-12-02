import 'dart:async';

import 'package:shared/shared.dart';
import 'package:tv_app/features/alarm_engine/domain/services/alarm_scheduler.dart';
import 'package:tv_app/features/alarms/domain/repositories/alarm_repository.dart';
import 'package:tv_app/features/pairing/data/datasources/paired_device_local_data_source.dart';
import 'package:tv_app/features/pairing/domain/entities/paired_device.dart';
import 'package:tv_app/features/playlist/domain/repositories/playlist_repository.dart';

class InMemoryAlarmRepository implements AlarmRepository {
  InMemoryAlarmRepository([Iterable<Alarm> initial = const []]) {
    for (final alarm in initial) {
      _alarms[alarm.id] = alarm;
    }
  }

  final _alarms = <String, Alarm>{};
  final _changes = StreamController<List<Alarm>>.broadcast();

  List<Alarm> get _all => _alarms.values.toList();

  @override
  Stream<List<Alarm>> watchAlarms() async* {
    yield _all;
    yield* _changes.stream;
  }

  @override
  Future<Result<List<Alarm>>> getAlarms() async => Result.ok(_all);

  @override
  Future<Result<Alarm>> getAlarm(String id) async {
    final alarm = _alarms[id];
    return alarm == null
        ? const Result.err(NotFoundFailure())
        : Result.ok(alarm);
  }

  @override
  Future<Result<Alarm>> saveAlarm(Alarm alarm) async {
    _alarms[alarm.id] = alarm;
    _changes.add(_all);
    return Result.ok(alarm);
  }

  @override
  Future<Result<void>> deleteAlarm(String id) async {
    if (_alarms.remove(id) == null) {
      return const Result.err(NotFoundFailure());
    }
    _changes.add(_all);
    return const Result.ok(null);
  }
}

class InMemoryPlaylistRepository implements PlaylistRepository {
  final _items = <PlaylistItem>[];
  final _changes = StreamController<List<PlaylistItem>>.broadcast();

  @override
  Stream<List<PlaylistItem>> watchPlaylist() async* {
    yield List.of(_items);
    yield* _changes.stream;
  }

  @override
  Future<Result<List<PlaylistItem>>> getPlaylist() async =>
      Result.ok(List.of(_items));

  @override
  Future<Result<PlaylistItem>> addItem({
    required String videoId,
    required String title,
    required String author,
  }) async {
    final item = PlaylistItem(
      id: IdGenerator.generate(),
      videoId: videoId,
      title: title,
      author: author,
      position: _items.length,
    );
    _items.add(item);
    _changes.add(List.of(_items));
    return Result.ok(item);
  }

  @override
  Future<Result<void>> removeItem(String id) async {
    _items.removeWhere((i) => i.id == id);
    return const Result.ok(null);
  }

  @override
  Future<Result<List<PlaylistItem>>> reorder(List<String> orderedIds) async {
    final byId = {for (final i in _items) i.id: i};
    _items
      ..clear()
      ..addAll([
        for (var p = 0; p < orderedIds.length; p++)
          byId[orderedIds[p]]!.copyWith(position: p),
      ]);
    return Result.ok(List.of(_items));
  }
}

class FakeAlarmScheduler implements AlarmScheduler {
  UpcomingAlarm? scheduled;
  int cancelCount = 0;
  String? launchAlarmId;
  bool windowActive = false;
  final fired = StreamController<String>.broadcast();

  @override
  Future<void> schedule(UpcomingAlarm upcoming) async => scheduled = upcoming;

  @override
  Future<void> cancel() async {
    scheduled = null;
    cancelCount++;
  }

  @override
  Stream<String> get firedAlarms => fired.stream;

  @override
  Future<String?> consumeLaunchAlarm() async {
    final id = launchAlarmId;
    launchAlarmId = null;
    return id;
  }

  @override
  Future<void> setAlarmWindowActive(bool active) async => windowActive = active;
}

/// In-memory replacement for the SQLite paired-device table.
class FakePairedDeviceStore implements PairedDeviceLocalDataSource {
  final devices = <String, (PairedDevice, String)>{};

  @override
  Future<List<PairedDevice>> getAll() async =>
      devices.values.map((e) => e.$1).toList();

  @override
  Future<PairedDevice?> findByTokenHash(String tokenHash) async {
    for (final (device, hash) in devices.values) {
      if (hash == tokenHash) return device;
    }
    return null;
  }

  @override
  Future<void> upsert(PairedDevice device, {required String tokenHash}) async =>
      devices[device.id] = (device, tokenHash);

  @override
  Future<void> touch(String id, DateTime at) async {}

  @override
  Future<bool> delete(String id) async => devices.remove(id) != null;
}
