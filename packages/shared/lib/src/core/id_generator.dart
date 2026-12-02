import 'dart:math';

/// Generates random, URL-safe identifiers and secrets.
abstract final class IdGenerator {
  static final Random _random = Random.secure();

  /// A hex string made of [bytes] cryptographically secure random bytes.
  static String generate({int bytes = 12}) {
    final buffer = StringBuffer();
    for (var i = 0; i < bytes; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// A numeric one-time code of exactly [length] digits (no leading zero).
  static String numericCode(int length) {
    assert(length > 0 && length < 10);
    final min = pow(10, length - 1).toInt();
    final max = pow(10, length).toInt();
    return (min + _random.nextInt(max - min)).toString();
  }
}
