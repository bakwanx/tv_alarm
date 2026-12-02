import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared/shared.dart';

import '../../domain/repositories/playlist_repository.dart';
import '../datasources/playlist_local_data_source.dart';

class PlaylistRepositoryImpl implements PlaylistRepository {
  PlaylistRepositoryImpl(this._local);

  final PlaylistLocalDataSource _local;
  final _changes = StreamController<List<PlaylistItem>>.broadcast();

  @override
  Stream<List<PlaylistItem>> watchPlaylist() async* {
    yield await _local.getAll();
    yield* _changes.stream;
  }

  @override
  Future<Result<List<PlaylistItem>>> getPlaylist() =>
      _guard(() async => Result.ok(await _local.getAll()));

  @override
  Future<Result<PlaylistItem>> addItem({
    required String videoId,
    required String title,
    required String author,
  }) => _guard(() async {
    final item = await _local.append(
      videoId: videoId,
      title: title,
      author: author,
    );
    await _notify();
    return Result.ok(item);
  });

  @override
  Future<Result<void>> removeItem(String id) => _guard(() async {
    final deleted = await _local.delete(id);
    if (!deleted) return const Result.err(NotFoundFailure('Video not found.'));
    await _notify();
    return const Result.ok(null);
  });

  @override
  Future<Result<List<PlaylistItem>>> reorder(List<String> orderedIds) =>
      _guard(() async {
        await _local.reorder(orderedIds);
        final items = await _local.getAll();
        _changes.add(items);
        return Result.ok(items);
      });

  Future<void> _notify() async => _changes.add(await _local.getAll());

  Future<Result<T>> _guard<T>(Future<Result<T>> Function() action) async {
    try {
      return await action();
    } on Object catch (e, s) {
      debugPrint('PlaylistRepository error: $e\n$s');
      return const Result.err(StorageFailure());
    }
  }
}
