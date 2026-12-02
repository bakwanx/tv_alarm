import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../../core/theme/tv_theme.dart';
import '../cubit/ringing_cubit.dart';
import 'playback_tracker.dart';

/// Plays the ringing queue in a chrome-less YouTube player.
///
/// Built for a TV that just woke from standby:
/// * waits for the network to come back before loading anything,
/// * retries the first video instead of skipping the whole playlist while
///   the connection settles,
/// * plays the queue in order and loops back to the first video (the cubit
///   wraps the index), advancing only on a genuine "ended" of the current
///   video (see [PlaybackTracker]),
/// * skips videos that error or never start,
/// * gives up (and lets the page play a chime) when nothing can play.
class YoutubeAlarmPlayer extends StatefulWidget {
  const YoutubeAlarmPlayer({super.key});

  @override
  State<YoutubeAlarmPlayer> createState() => _YoutubeAlarmPlayerState();
}

class _YoutubeAlarmPlayerState extends State<YoutubeAlarmPlayer> {
  static const _networkTimeout = Duration(seconds: 60);
  static const _startTimeout = Duration(seconds: 25);
  static const _retriesBeforeFirstPlay = 2;

  late final YoutubePlayerController _player = YoutubePlayerController(
    params: const YoutubePlayerParams(
      showControls: false,
      showFullscreenButton: false,
      enableKeyboard: false,
      enableCaption: false,
      showVideoAnnotations: false,
      strictRelatedVideos: true,
      pointerEvents: PointerEvents.none,
    ),
  );

  late final StreamSubscription<YoutubePlayerValue> _valueSub;
  final _tracker = PlaybackTracker();
  Timer? _startWatchdog;
  bool _connecting = true;
  bool _everPlayed = false;
  int _consecutiveFailures = 0;

  /// Identifies the current load; stale callbacks for older loads are ignored.
  int _loadToken = 0;
  int _handledToken = -1;

  RingingCubit get _cubit => context.read<RingingCubit>();

  @override
  void initState() {
    super.initState();
    _valueSub = _player.stream.listen(_onPlayerValue);
    _start();
  }

  Future<void> _start() async {
    final online = await _waitForYoutube();
    if (!mounted) return;
    if (!online) {
      _cubit.playbackUnavailable();
      return;
    }
    setState(() => _connecting = false);
    _load(_cubit.state);
  }

  /// Wi-Fi usually needs a few seconds to reconnect after standby.
  static Future<bool> _waitForYoutube() async {
    final deadline = DateTime.now().add(_networkTimeout);
    while (DateTime.now().isBefore(deadline)) {
      try {
        final result = await InternetAddress.lookup(
          'www.youtube.com',
        ).timeout(const Duration(seconds: 3));
        if (result.isNotEmpty) return true;
      } on Object {
        // Not online yet.
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    return false;
  }

  void _load(RingingState state) {
    final item = state.current;
    if (item == null || _connecting) return;
    final token = ++_loadToken;
    _tracker.reset();
    // Clear the previous video's "ended" / error so they are not re-read
    // as belonging to the new video.
    _player.update(
      playerState: PlayerState.unStarted,
      error: YoutubeError.none,
    );
    _player.loadVideoById(videoId: item.videoId);
    _startWatchdog?.cancel();
    _startWatchdog = Timer(_startTimeout, () => _onFailure(token));
  }

  void _onPlayerValue(YoutubePlayerValue value) {
    final token = _loadToken;
    switch (_tracker.onValue(value)) {
      case PlaybackEvent.started:
        _startWatchdog?.cancel();
        _everPlayed = true;
        _consecutiveFailures = 0;
      case PlaybackEvent.ended:
        // Next video; after the last one the cubit wraps to the first.
        _finish(token, _cubit.next);
      case PlaybackEvent.failed:
        // Give the user a moment to see what happened, then move on.
        Future<void>.delayed(
          const Duration(seconds: 2),
          () => _onFailure(token),
        );
      case null:
        break;
    }
  }

  void _onFailure(int token) {
    _finish(token, () {
      _consecutiveFailures++;
      final queueLength = _cubit.state.queue.length;
      if (_consecutiveFailures >= queueLength + _retriesBeforeFirstPlay) {
        _cubit.playbackUnavailable();
      } else if (!_everPlayed &&
          _consecutiveFailures <= _retriesBeforeFirstPlay) {
        // Probably the connection, not the video: try it again.
        Future<void>.delayed(const Duration(seconds: 3), () {
          if (mounted) _load(_cubit.state);
        });
      } else {
        _cubit.next();
      }
    });
  }

  /// Runs [action] at most once per load.
  void _finish(int token, VoidCallback action) {
    if (!mounted || token != _loadToken || _handledToken == token) return;
    _handledToken = token;
    _startWatchdog?.cancel();
    action();
  }

  @override
  void dispose() {
    _startWatchdog?.cancel();
    _valueSub.cancel();
    _player.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RingingCubit, RingingState>(
      listenWhen: (previous, current) =>
          current.isRinging && previous.playCount != current.playCount,
      listener: (context, state) => _load(state),
      // The WebView must never take D-pad focus from the alarm controls.
      child: ExcludeFocus(
        child: Stack(
          alignment: Alignment.center,
          children: [
            YoutubePlayer(
              controller: _player,
              backgroundColor: Colors.black,
              autoFullScreen: false,
              enableFullScreenOnVerticalDrag: false,
            ),
            if (_connecting)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: context.tv(28),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: TvColors.amber,
                    ),
                  ),
                  SizedBox(height: context.tv(14)),
                  Text(
                    'Connecting to the internet…',
                    style: TextStyle(
                      fontSize: context.tv(14),
                      color: TvColors.textSecondary,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
