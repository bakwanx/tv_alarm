part of 'ringing_cubit.dart';

class RingingState extends Equatable {
  const RingingState({
    this.session,
    this.queue = const [],
    this.index = 0,
    this.playCount = 0,
    this.loading = false,
    this.offline = false,
  });

  final RingingSession? session;
  final List<PlaylistItem> queue;
  final int index;

  /// Incremented every time a (possibly identical) video must start, so the
  /// page reloads the player even when a one-video playlist loops.
  final int playCount;
  final bool loading;

  /// YouTube could not be reached; the page falls back to a chime.
  final bool offline;

  bool get isRinging => session != null;

  PlaylistItem? get current => queue.isEmpty ? null : queue[index];

  RingingState copyWith({int? index, int? playCount, bool? offline}) =>
      RingingState(
        session: session,
        queue: queue,
        index: index ?? this.index,
        playCount: playCount ?? this.playCount,
        loading: loading,
        offline: offline ?? this.offline,
      );

  @override
  List<Object?> get props => [
    session,
    queue,
    index,
    playCount,
    loading,
    offline,
  ];
}
