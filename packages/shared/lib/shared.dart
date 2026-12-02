/// Code shared by the Wakelist TV app and the Wakelist Remote app.
///
/// Contains the domain entities both apps agree on, the LAN protocol
/// contract (ports, routes, payloads) and small pure-Dart utilities.
library;

export 'src/core/failure.dart';
export 'src/core/id_generator.dart';
export 'src/core/result.dart';
export 'src/entities/alarm.dart';
export 'src/entities/playlist_item.dart';
export 'src/entities/tv_info.dart';
export 'src/entities/tv_status.dart';
export 'src/entities/upcoming_alarm.dart';
export 'src/entities/weekday.dart';
export 'src/protocol/api_error.dart';
export 'src/protocol/api_routes.dart';
export 'src/protocol/discovery.dart';
export 'src/protocol/pairing.dart';
export 'src/protocol/protocol.dart';
export 'src/utils/alarm_schedule.dart';
export 'src/utils/youtube_link.dart';
