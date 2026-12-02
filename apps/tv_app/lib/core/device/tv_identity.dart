import 'package:shared/shared.dart';

import '../database/app_database.dart';
import '../platform/tv_platform.dart';

/// Stable identity of this TV, announced on the network and to paired phones.
class TvIdentity {
  const TvIdentity({required this.id, required this.name});

  static const appVersion = '1.0.2';

  final String id;
  final String name;

  TvInfo toInfo() => TvInfo(
    id: id,
    name: name,
    apiVersion: WakelistProtocol.apiVersion,
    appVersion: appVersion,
  );

  static Future<TvIdentity> load(
    AppDatabase database,
    TvPlatform platform,
  ) async {
    var id = await database.getSetting('tv_id');
    if (id == null) {
      id = IdGenerator.generate();
      await database.setSetting('tv_id', id);
    }
    final deviceName = (await platform.deviceName())?.trim();
    return TvIdentity(
      id: id,
      name: deviceName == null || deviceName.isEmpty
          ? 'Wakelist TV'
          : deviceName,
    );
  }
}
