import 'package:shared/shared.dart';

import '../../../../core/network/api_client.dart';

class AlarmRemoteDataSource {
  const AlarmRemoteDataSource(this._client);

  final ApiClient _client;

  Future<List<Alarm>> getAlarms() async {
    final json = (await _client.get(ApiRoutes.alarms) as Map)
        .cast<String, Object?>();
    return (json['alarms'] as List)
        .map((e) => Alarm.fromJson((e as Map).cast()))
        .toList(growable: false);
  }

  Future<Alarm> create(Alarm draft) async {
    final body = draft.toJson()..remove('id');
    final json = await _client.post(ApiRoutes.alarms, body);
    return Alarm.fromJson((json as Map).cast());
  }

  Future<Alarm> update(Alarm alarm) async {
    final json = await _client.put(ApiRoutes.alarm(alarm.id), alarm.toJson());
    return Alarm.fromJson((json as Map).cast());
  }

  Future<void> delete(String id) => _client.delete(ApiRoutes.alarm(id));
}
