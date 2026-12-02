import 'dart:convert';

import 'package:shared/shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/tv_session.dart';

/// Persists the paired TV and this phone's stable device id.
class SessionLocalDataSource {
  SessionLocalDataSource(this._prefs);

  static const _sessionKey = 'wakelist.session';
  static const _deviceIdKey = 'wakelist.device_id';

  final SharedPreferencesAsync _prefs;

  Future<TvSession?> read() async {
    final raw = await _prefs.getString(_sessionKey);
    if (raw == null) return null;
    try {
      return TvSession.fromJson((jsonDecode(raw) as Map).cast());
    } on Object {
      await clear();
      return null;
    }
  }

  Future<void> write(TvSession session) =>
      _prefs.setString(_sessionKey, jsonEncode(session.toJson()));

  Future<void> clear() => _prefs.remove(_sessionKey);

  Future<String> deviceId() async {
    final existing = await _prefs.getString(_deviceIdKey);
    if (existing != null) return existing;
    final id = IdGenerator.generate();
    await _prefs.setString(_deviceIdKey, id);
    return id;
  }
}
