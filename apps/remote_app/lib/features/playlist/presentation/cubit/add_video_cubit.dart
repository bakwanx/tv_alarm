import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/video_preview.dart';
import '../../domain/usecases/playlist_usecases.dart';

enum AddVideoStatus { empty, resolving, ready, invalid, adding, added }

class AddVideoState extends Equatable {
  const AddVideoState({
    this.status = AddVideoStatus.empty,
    this.preview,
    this.error,
  });

  final AddVideoStatus status;
  final VideoPreview? preview;
  final String? error;

  @override
  List<Object?> get props => [status, preview, error];
}

class AddVideoCubit extends Cubit<AddVideoState> {
  AddVideoCubit({
    required PreviewVideo previewVideo,
    required AddVideo addVideo,
  }) : _previewVideo = previewVideo,
       _addVideo = addVideo,
       super(const AddVideoState());

  final PreviewVideo _previewVideo;
  final AddVideo _addVideo;
  Timer? _debounce;
  int _request = 0;

  void onLinkChanged(String link) {
    _debounce?.cancel();
    if (link.trim().isEmpty) {
      emit(const AddVideoState());
      return;
    }
    emit(const AddVideoState(status: AddVideoStatus.resolving));
    _debounce = Timer(const Duration(milliseconds: 350), () => _resolve(link));
  }

  Future<void> _resolve(String link) async {
    final request = ++_request;
    final result = await _previewVideo(link);
    if (isClosed || request != _request) return;
    emit(
      result.fold(
        (failure) => AddVideoState(
          status: AddVideoStatus.invalid,
          error: failure.message,
        ),
        (preview) =>
            AddVideoState(status: AddVideoStatus.ready, preview: preview),
      ),
    );
  }

  Future<void> add() async {
    final preview = state.preview;
    if (preview == null || state.status == AddVideoStatus.adding) return;
    emit(AddVideoState(status: AddVideoStatus.adding, preview: preview));
    final result = await _addVideo(preview);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => AddVideoState(
          status: AddVideoStatus.ready,
          preview: preview,
          error: failure.message,
        ),
        (_) => AddVideoState(status: AddVideoStatus.added, preview: preview),
      ),
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
