/// HTTP routes exposed by the TV. All bodies are JSON.
///
/// Every route except [info] and [pair] requires the header
/// `Authorization: Bearer <token>` with the token returned by [pair].
abstract final class ApiRoutes {
  static const String base = '/api/v1';

  /// GET -> [TvInfo]. Public.
  static const String info = '$base/info';

  /// POST [PairRequest] -> [PairResponse]. Public, protected by the OTP.
  static const String pair = '$base/pair';

  /// POST -> revokes the calling device's token.
  static const String unpair = '$base/unpair';

  /// GET -> [TvStatus].
  static const String status = '$base/status';

  /// GET -> {"alarms": [Alarm]}; POST Alarm -> Alarm.
  static const String alarms = '$base/alarms';

  /// PUT Alarm -> Alarm; DELETE.
  static String alarm(String id) => '$alarms/$id';

  /// GET -> {"items": [PlaylistItem]}; POST {videoId,title,author} -> item.
  static const String playlist = '$base/playlist';

  /// DELETE.
  static String playlistItem(String id) => '$playlist/$id';

  /// PUT {"ids": [...]} -> {"items": [PlaylistItem]}.
  static const String playlistOrder = '$playlist/order';

  /// POST -> starts a test alarm right now, or with {"delaySeconds": 120}
  /// schedules it (turn the TV off meanwhile to test waking up).
  static const String ringingTest = '$base/ringing/test';

  /// POST -> stops the ringing alarm.
  static const String ringingStop = '$base/ringing/stop';

  /// POST {"minutes": 10} -> snoozes the ringing alarm.
  static const String ringingSnooze = '$base/ringing/snooze';
}
