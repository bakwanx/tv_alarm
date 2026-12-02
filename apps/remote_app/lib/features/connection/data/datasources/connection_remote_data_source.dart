import 'package:shared/shared.dart';

import '../../../../core/network/api_client.dart';

class ConnectionRemoteDataSource {
  const ConnectionRemoteDataSource(this._client);

  final ApiClient _client;

  Future<TvInfo> getInfo(String host, int port) async {
    final json = await _client.sendTo(host, port, 'GET', ApiRoutes.info);
    return TvInfo.fromJson((json as Map).cast());
  }

  Future<PairResponse> pair(String host, int port, PairRequest request) async {
    final json = await _client.sendTo(
      host,
      port,
      'POST',
      ApiRoutes.pair,
      body: request.toJson(),
    );
    return PairResponse.fromJson((json as Map).cast());
  }

  Future<void> unpair() => _client.post(ApiRoutes.unpair);
}
