import 'dart:async';

import 'package:flutter/services.dart';

/// Bridge to `MainActivity.kt`: device name, and links shared to Wakelist
/// from other apps (YouTube "Share" -> Wakelist).
class RemotePlatform {
  RemotePlatform() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedText' && call.arguments is String) {
        _sharedText.add(call.arguments as String);
      }
      return null;
    });
  }

  static const _channel = MethodChannel('app.wakelist.remote/platform');

  final _sharedText = StreamController<String>.broadcast();

  /// Text shared to the app while it is running.
  Stream<String> get sharedText => _sharedText.stream;

  /// Text that launched the app via "Share", consumed once.
  Future<String?> consumeInitialSharedText() =>
      _invoke<String>('consumeSharedText');

  Future<String> deviceName() async =>
      await _invoke<String>('deviceName') ?? 'Phone';

  Future<T?> _invoke<T>(String method) async {
    try {
      return await _channel.invokeMethod<T>(method);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
