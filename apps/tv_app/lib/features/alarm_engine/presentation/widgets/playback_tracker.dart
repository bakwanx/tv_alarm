import 'package:youtube_player_iframe/youtube_player_iframe.dart';

enum PlaybackEvent { started, ended, failed }

/// Turns the YouTube player's value stream into one-shot events for the
/// video that is currently loaded.
///
/// The controller re-emits its whole value on every change, so after the
/// next video is loaded the stream can still carry the previous video's
/// `ended` state or error. Reacting to those would skip through the whole
/// playlist in a loop. Events are therefore only accepted once the new load
/// is armed, and `ended` only after the new video actually played.
class PlaybackTracker {
  bool _armed = false;
  bool _played = false;
  bool _reported = false;

  /// Call right before loading a new video.
  void reset() {
    _armed = false;
    _played = false;
    _reported = false;
  }

  PlaybackEvent? onValue(YoutubePlayerValue value) {
    final state = value.playerState;
    if (!_armed) {
      // Stale values from the previous video are "ended" or an error.
      if (state == PlayerState.ended || value.hasError) return null;
      _armed = true;
    }
    if (_reported) return null;

    if (value.hasError) {
      _reported = true;
      return PlaybackEvent.failed;
    }
    if (state == PlayerState.playing && !_played) {
      _played = true;
      return PlaybackEvent.started;
    }
    if (state == PlayerState.ended && _played) {
      _reported = true;
      return PlaybackEvent.ended;
    }
    return null;
  }
}
