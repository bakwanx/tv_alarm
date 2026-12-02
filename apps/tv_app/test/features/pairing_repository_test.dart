import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';
import 'package:tv_app/features/pairing/data/repositories/pairing_repository_impl.dart';

import '../helpers/fakes.dart';

void main() {
  var now = DateTime(2026, 10, 5, 12);
  late FakePairedDeviceStore store;
  late PairingRepositoryImpl repository;

  setUp(() {
    now = DateTime(2026, 10, 5, 12);
    store = FakePairedDeviceStore();
    var next = 10000;
    repository = PairingRepositoryImpl(
      store,
      clock: () => now,
      codeGenerator: () => '${next++}',
    );
  });

  PairRequest request(String otp) =>
      PairRequest(otp: otp, deviceId: 'phone-1', deviceName: 'Pixel 9');

  const wrongCode = '99999';

  test('rejects pairing while the pairing screen is closed', () async {
    final result = await repository.pair(request('12345'));
    expect(
      (result.failureOrNull! as PairingFailure).code,
      ApiErrorCode.pairingClosed,
    );
  });

  test('accepts the displayed code once and issues a working token', () async {
    final session = repository.openPairingWindow();
    expect(session.code, matches(RegExp(r'^\d{5}$')));

    final grant = (await repository.pair(request(session.code))).valueOrNull!;
    expect(grant.token, hasLength(64));
    expect(grant.device.name, 'Pixel 9');

    // The raw token is never stored.
    final (_, storedHash) = store.devices['phone-1']!;
    expect(storedHash, isNot(grant.token));

    final auth = await repository.authenticate(grant.token);
    expect(auth.valueOrNull?.id, 'phone-1');

    // Codes are single use.
    final reused = await repository.pair(request(session.code));
    expect(reused.isErr, isTrue);
  });

  test('locks pairing after too many wrong codes', () async {
    repository.openPairingWindow();
    Result<Object?> last = const Result.ok(null);
    for (var i = 0; i < WakelistProtocol.maxOtpAttempts; i++) {
      last = await repository.pair(request(wrongCode));
    }
    expect(
      (last.failureOrNull! as PairingFailure).code,
      ApiErrorCode.tooManyAttempts,
    );

    // Even the new, correct code is refused during the lockout...
    final rotated = await repository.watchOtpSession().first;
    final duringLock = await repository.pair(request(rotated!.code));
    expect(
      (duringLock.failureOrNull! as PairingFailure).code,
      ApiErrorCode.tooManyAttempts,
    );

    // ...and accepted afterwards.
    now = now.add(WakelistProtocol.otpLockout + const Duration(seconds: 1));
    final afterLock = await repository.pair(request(rotated.code));
    expect(afterLock.isOk, isTrue);
  });

  test('rejects an expired code', () async {
    final session = repository.openPairingWindow();
    now = now.add(WakelistProtocol.otpValidity + const Duration(seconds: 1));
    final result = await repository.pair(request(session.code));
    expect(
      (result.failureOrNull! as PairingFailure).code,
      ApiErrorCode.invalidOtp,
    );
  });

  test('revoked devices can no longer authenticate', () async {
    final session = repository.openPairingWindow();
    final grant = (await repository.pair(request(session.code))).valueOrNull!;

    await repository.revoke('phone-1');

    final auth = await repository.authenticate(grant.token);
    expect(auth.failureOrNull, isA<UnauthorizedFailure>());
  });
}
