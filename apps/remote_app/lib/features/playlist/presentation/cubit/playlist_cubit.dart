import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../domain/usecases/playlist_usecases.dart';

enum PlaylistStatus { loading, ready, failure }

class PlaylistState extends Equatable {
  const PlaylistState({
    this.status = PlaylistStatus.loading,
    this.items = const [],
    this.failure,
    this.message,
  });

  final PlaylistStatus status;
  final List<PlaylistItem> items;
  final Failure? failure;
  final String? message;

  PlaylistState copyWith({
    PlaylistStatus? status,
    List<PlaylistItem>? items,
    String? message,
  }) => PlaylistState(
    status: status ?? this.status,
    items: items ?? this.items,
    failure: failure,
    message: message,
  );

  @override
  List<Object?> get props => [status, items, failure, message];
}

class PlaylistCubit extends Cubit<PlaylistState> {
  PlaylistCubit({
    required GetPlaylist getPlaylist,
    required RemoveVideo removeVideo,
    required ReorderPlaylist reorderPlaylist,
  }) : _getPlaylist = getPlaylist,
       _removeVideo = removeVideo,
       _reorderPlaylist = reorderPlaylist,
       super(const PlaylistState());

  final GetPlaylist _getPlaylist;
  final RemoveVideo _removeVideo;
  final ReorderPlaylist _reorderPlaylist;

  Future<void> load() async {
    final result = await _getPlaylist();
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        emit(PlaylistState(status: PlaylistStatus.ready, items: value));
      case Err(:final failure):
        emit(
          state.items.isEmpty
              ? PlaylistState(status: PlaylistStatus.failure, failure: failure)
              : state.copyWith(message: failure.message),
        );
    }
  }

  Future<void> remove(PlaylistItem item) async {
    final previous = state.items;
    emit(
      state.copyWith(items: previous.where((i) => i.id != item.id).toList()),
    );
    final result = await _removeVideo(item.id);
    if (result case Err(:final failure)) {
      emit(state.copyWith(items: previous, message: failure.message));
    }
  }

  /// Optimistic move with [ReorderableListView] index semantics.
  Future<void> move(int oldIndex, int newIndex) async {
    final previous = state.items;
    final items = [...previous];
    final target = newIndex > oldIndex ? newIndex - 1 : newIndex;
    items.insert(target, items.removeAt(oldIndex));
    emit(state.copyWith(items: items));

    final result = await _reorderPlaylist(items.map((i) => i.id).toList());
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(items: value));
      case Err(:final failure):
        emit(state.copyWith(items: previous, message: failure.message));
        await load();
    }
  }
}
