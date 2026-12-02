import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared/shared.dart';

import '../../domain/entities/otp_session.dart';
import '../../domain/entities/paired_device.dart';
import '../../domain/entities/pairing_grant.dart';
import '../../domain/repositories/pairing_repository.dart';
import '../datasources/paired_device_local_data_source.dart';

/// Pairing security model:
/// * A 5-digit code is only accepted while the pairing screen is open on the
///   TV, so someone on the network cannot pair without seeing the TV.
/// * Codes rotate every [WakelistProtocol.otpValidity] and after every
///   successful pairing (single use).
/// * After [WakelistProtocol.maxOtpAttempts] wrong guesses the code is
///   replaced and pairing is locked for [WakelistProtocol.otpLockout].
/// * Phones receive a random 256-bit token; only its SHA-256 is stored.
class PairingRepositoryImpl implements PairingRepository {
  PairingRepositoryImpl(
    this._local, {
    DateTime Function()? clock,
    String Function()? codeGenerator,
  }) : _clock = clock ?? DateTime.now,
       _generateCode =
           codeGenerator ??
           (() => IdGenerator.numericCode(WakelistProtocol.otpLength));

  static const _touchInterval = Duration(minutes: 1);

  final PairedDeviceLocalDataSource _local;
  final DateTime Function() _clock;
  final String Function() _generateCode;

  final _sessionController = StreamController<OtpSession?>.broadcast();
  final _pairedController = StreamController<PairedDevice>.broadcast();
  final _devicesController = StreamController<List<PairedDevice>>.broadcast();

  OtpSession? _session;

  @override
  Stream<OtpSession?> watchOtpSession() async* {
    yield _session;
    yield* _sessionController.stream;
  }

  @override
  Stream<PairedDevice> get onDevicePaired => _pairedController.stream;

  @override
  OtpSession openPairingWindow() {
    final session = _newSession();
    _setSession(session);
    return session;
  }

  @override
  void closePairingWindow() => _setSession(null);

  @override
  Future<Result<PairingGrant>> pair(PairRequest request) async {
    final now = _clock();
    final session = _session;

    if (session == null) {
      return const Result.err(
        PairingFailure(
          'Pairing is not open. On the TV choose "Pair phone" first.',
          code: ApiErrorCode.pairingClosed,
        ),
      );
    }
    if (session.isLocked(now)) {
      final wait = session.lockedUntil!.difference(now).inSeconds + 1;
      return Result.err(
        PairingFailure(
          'Too many wrong codes. Try again in $wait seconds.',
          code: ApiErrorCode.tooManyAttempts,
        ),
      );
    }
    if (session.isExpired(now)) {
      _setSession(_newSession());
      return const Result.err(
        PairingFailure(
          'That code expired. Enter the new code shown on the TV.',
          code: ApiErrorCode.invalidOtp,
        ),
      );
    }

    if (!_constantTimeEquals(request.otp, session.code)) {
      final attempts = session.failedAttempts + 1;
      if (attempts >= WakelistProtocol.maxOtpAttempts) {
        _setSession(
          _newSession(lockedUntil: now.add(WakelistProtocol.otpLockout)),
        );
        return Result.err(
          PairingFailure(
            'Too many wrong codes. Wait '
            '${WakelistProtocol.otpLockout.inSeconds} seconds and use the '
            'new code on the TV.',
            code: ApiErrorCode.tooManyAttempts,
          ),
        );
      }
      _setSession(session.copyWith(failedAttempts: attempts));
      final left = WakelistProtocol.maxOtpAttempts - attempts;
      return Result.err(
        PairingFailure(
          'Wrong code. $left ${left == 1 ? 'attempt' : 'attempts'} left.',
          code: ApiErrorCode.invalidOtp,
        ),
      );
    }

    try {
      final token = IdGenerator.generate(bytes: 32);
      final name = request.deviceName.isEmpty
          ? 'Phone'
          : request.deviceName.substring(
              0,
              request.deviceName.length.clamp(0, 40),
            );
      final device = PairedDevice(
        id: request.deviceId,
        name: name,
        pairedAt: now,
        lastSeenAt: now,
      );
      await _local.upsert(device, tokenHash: _hash(token));
      // Codes are single use.
      _setSession(_newSession());
      _pairedController.add(device);
      await _notifyDevices();
      return Result.ok(PairingGrant(device: device, token: token));
    } on Object catch (e) {
      debugPrint('Pairing failed: $e');
      return const Result.err(StorageFailure());
    }
  }

  @override
  Future<Result<PairedDevice>> authenticate(String token) async {
    try {
      final device = await _local.findByTokenHash(_hash(token));
      if (device == null) return const Result.err(UnauthorizedFailure());
      final now = _clock();
      if (now.difference(device.lastSeenAt) > _touchInterval) {
        await _local.touch(device.id, now);
      }
      return Result.ok(device);
    } on Object catch (e) {
      debugPrint('Authentication failed: $e');
      return const Result.err(StorageFailure());
    }
  }

  @override
  Stream<List<PairedDevice>> watchPairedDevices() async* {
    yield await _local.getAll();
    yield* _devicesController.stream;
  }

  @override
  Future<Result<void>> revoke(String deviceId) async {
    try {
      final deleted = await _local.delete(deviceId);
      if (!deleted) {
        return const Result.err(NotFoundFailure('Device not found.'));
      }
      await _notifyDevices();
      return const Result.ok(null);
    } on Object {
      return const Result.err(StorageFailure());
    }
  }

  OtpSession _newSession({DateTime? lockedUntil}) {
    final now = _clock();
    final start = lockedUntil ?? now;
    return OtpSession(
      code: _generateCode(),
      issuedAt: start,
      expiresAt: start.add(WakelistProtocol.otpValidity),
      lockedUntil: lockedUntil,
    );
  }

  void _setSession(OtpSession? session) {
    _session = session;
    _sessionController.add(session);
  }

  Future<void> _notifyDevices() async =>
      _devicesController.add(await _local.getAll());

  static String _hash(String token) =>
      sha256.convert(utf8.encode(token)).toString();

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
