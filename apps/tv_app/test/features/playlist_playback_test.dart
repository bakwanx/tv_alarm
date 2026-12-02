import 'package:flutter_test/flutter_test.dart';
import 'package:tv_app/features/alarm_engine/domain/services/alarm_engine.dart';
import 'package:tv_app/features/alarm_engine/domain/usecases/ringing_usecases.dart';
import 'package:tv_app/features/alarm_engine/presentation/cubit/ringing_cubit.dart';
import 'package:tv_app/features/alarm_engine/presentation/widgets/playback_tracker.dart';
import 'package:tv_app/features/playlist/domain/usecases/get_playlist.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../helpers/fakes.dart';

YoutubePlayerValue value(
  PlayerState state, [
  YoutubeError error = YoutubeError.none,
]) => YoutubePlayerValue(playerState: state, error: error);

void main() {
  group('PlaybackTracker', () {
    test('reports start and end of a video exactly once', () {
      final tracker = PlaybackTracker()..reset();
      expect(tracker.onValue(value(PlayerState.unStarted)), isNull);
      expect(tracker.onValue(value(PlayerState.buffering)), isNull);
      expect(
        tracker.onValue(value(PlayerState.playing)),
        PlaybackEvent.started,
      );
      expect(tracker.onValue(value(PlayerState.playing)), isNull);
      expect(tracker.onValue(value(PlayerState.ended)), PlaybackEvent.ended);
      expect(tracker.onValue(value(PlayerState.ended)), isNull);
    });

    test(
      'ignores the previous video\'s "ended" after loading the next one',
      () {
        // This was the bug: the stale "ended" re-emitted after loading the
        // next video counted as that video ending, skipping forever.
        final tracker = PlaybackTracker()..reset();
        tracker.onValue(value(PlayerState.playing));
        expect(tracker.onValue(value(PlayerState.ended)), PlaybackEvent.ended);

        tracker.reset(); // next video loaded
        expect(tracker.onValue(value(PlayerState.ended)), isNull);
        expect(tracker.onValue(value(PlayerState.ended)), isNull);
        expect(tracker.onValue(value(PlayerState.unStarted)), isNull);
        // Still not ended: the new video has not played yet.
        expect(tracker.onValue(value(PlayerState.ended)), isNull);
        expect(
          tracker.onValue(value(PlayerState.playing)),
          PlaybackEvent.started,
        );
        expect(tracker.onValue(value(PlayerState.ended)), PlaybackEvent.ended);
      },
    );

    test('ignores a stale error but reports an error of the new video', () {
      final tracker = PlaybackTracker()..reset();
      final stale = value(PlayerState.unStarted, YoutubeError.notEmbeddable);
      expect(tracker.onValue(stale), isNull);
      expect(tracker.onValue(value(PlayerState.unStarted)), isNull);
      expect(
        tracker.onValue(
          value(PlayerState.unStarted, YoutubeError.videoNotFound),
        ),
        PlaybackEvent.failed,
      );
    });
  });

  group('RingingCubit queue', () {
    Future<RingingCubit> ringingWith(int videos) async {
      final playlist = InMemoryPlaylistRepository();
      for (var i = 0; i < videos; i++) {
        await playlist.addItem(
          videoId: 'video${i.toString().padLeft(6, '0')}',
          title: 'Video $i',
          author: '',
        );
      }
      final engine = AlarmEngine(
        alarmRepository: InMemoryAlarmRepository(),
        scheduler: FakeAlarmScheduler(),
      );
      final cubit = RingingCubit(
        watchRinging: WatchRinging(engine),
        getPlaylist: GetPlaylist(playlist),
        stopRinging: StopRinging(engine),
        snoozeRinging: SnoozeRinging(engine),
      );
      engine.triggerTest();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.queue, hasLength(videos));
      return cubit;
    }

    test('plays in order and wraps from the last video to the first', () async {
      final cubit = await ringingWith(3);
      final played = [cubit.state.current!.title];
      for (var i = 0; i < 4; i++) {
        cubit.next();
        played.add(cubit.state.current!.title);
      }
      expect(played, ['Video 0', 'Video 1', 'Video 2', 'Video 0', 'Video 1']);
      await cubit.close();
    });

    test('a single video repeats (new play request each time)', () async {
      final cubit = await ringingWith(1);
      final before = cubit.state.playCount;
      cubit.next();
      expect(cubit.state.index, 0);
      expect(cubit.state.playCount, before + 1);
      await cubit.close();
    });
  });
}
