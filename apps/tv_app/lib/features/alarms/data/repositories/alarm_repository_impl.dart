import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared/shared.dart';

import '../../domain/repositories/alarm_repository.dart';
import '../datasources/alarm_local_data_source.dart';

class AlarmRepositoryImpl implements AlarmRepository {
  AlarmRepositoryImpl(this._local);

  final AlarmLocalDataSource _local;
  final _changes = StreamController<List<Alarm>>.broadcast();

  @override
  Stream<List<Alarm>> watchAlarms() async* {
    yield await _local.getAll();
    yield* _changes.stream;
  }

  @override
  Future<Result<List<Alarm>>> getAlarms() =>
      _guard(() async => Result.ok(await _local.getAll()));

  @override
  Future<Result<Alarm>> getAlarm(String id) => _guard(() async {
    final alarm = await _local.getById(id);
    return alarm == null
        ? const Result.err(NotFoundFailure('Alarm not found.'))
        : Result.ok(alarm);
  });

  @override
  Future<Result<Alarm>> saveAlarm(Alarm alarm) => _guard(() async {
    await _local.upsert(alarm);
    await _notify();
    return Result.ok(alarm);
  });

  @override
  Future<Result<void>> deleteAlarm(String id) => _guard(() async {
    final deleted = await _local.delete(id);
    if (!deleted) return const Result.err(NotFoundFailure('Alarm not found.'));
    await _notify();
    return const Result.ok(null);
  });

  Future<void> _notify() async => _changes.add(await _local.getAll());

  Future<Result<T>> _guard<T>(Future<Result<T>> Function() action) async {
    try {
      return await action();
    } on Object catch (e, s) {
      debugPrint('AlarmRepository error: $e\n$s');
      return const Result.err(StorageFailure());
    }
  }
}
