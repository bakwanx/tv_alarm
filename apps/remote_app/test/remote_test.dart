import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remote_app/core/network/api_exception.dart';
import 'package:remote_app/features/alarms/domain/repositories/alarm_repository.dart';
import 'package:remote_app/features/alarms/domain/usecases/alarm_usecases.dart';
import 'package:remote_app/features/alarms/presentation/cubit/alarms_cubit.dart';
import 'package:remote_app/features/connection/domain/entities/discovered_tv.dart';
import 'package:remote_app/features/connection/domain/entities/tv_session.dart';
import 'package:remote_app/features/connection/domain/repositories/connection_repository.dart';
import 'package:remote_app/features/connection/domain/usecases/connection_usecases.dart';
import 'package:remote_app/features/connection/presentation/cubit/pair_cubit.dart';
import 'package:shared/shared.dart';

class FakeAlarmRepository implements AlarmRepository {
  List<Alarm> alarms = [];
  Failure? updateFailure;

  @override
  Future<Result<List<Alarm>>> getAlarms() async => Result.ok(alarms);

  @override
  Future<Result<Alarm>> createAlarm(Alarm draft) async =>
      Result.ok(draft.copyWith(id: 'new'));

  @override
  Future<Result<Alarm>> updateAlarm(Alarm alarm) async =>
      updateFailure != null ? Result.err(updateFailure!) : Result.ok(alarm);

  @override
  Future<Result<void>> deleteAlarm(String id) async => const Result.ok(null);
}

class FakeConnectionRepository implements ConnectionRepository {
  (String, int)? probed;
  String? acceptedOtp;

  @override
  Future<Result<DiscoveredTv>> probe(String host, int port) async {
    probed = (host, port);
    return Result.ok(
      DiscoveredTv(id: 'tv', name: 'TV', host: host, port: port),
    );
  }

  @override
  Future<Result<TvSession>> pair(DiscoveredTv tv, String otp) async =>
      otp == acceptedOtp
      ? Result.ok(
          TvSession(
            tvId: tv.id,
            tvName: tv.name,
            host: tv.host,
            port: tv.port,
            token: 't',
          ),
        )
      : const Result.err(
          PairingFailure('Wrong code.', code: ApiErrorCode.invalidOtp),
        );

  @override
  Stream<DiscoveredTv> discover() => const Stream.empty();

  @override
  Future<TvSession?> restoreSession() async => null;

  @override
  Future<void> disconnect({bool notifyTv = true}) async {}

  @override
  Stream<void> get onSessionRevoked => const Stream.empty();
}

void main() {
  group('mapExceptionToFailure', () {
    ApiException api(String code) =>
        ApiException(statusCode: 400, code: code, message: 'msg');

    test('maps protocol error codes to domain failures', () {
      expect(
        mapExceptionToFailure(api(ApiErrorCode.unauthorized)),
        isA<UnauthorizedFailure>(),
      );
      expect(
        mapExceptionToFailure(api(ApiErrorCode.tooManyAttempts)),
        const PairingFailure('msg', code: ApiErrorCode.tooManyAttempts),
      );
      expect(
        mapExceptionToFailure(api(ApiErrorCode.badRequest)),
        const ValidationFailure('msg'),
      );
      expect(
        mapExceptionToFailure(const NetworkException('offline')),
        isA<NetworkFailure>(),
      );
    });
  });

  group('FindTvByAddress', () {
    late FakeConnectionRepository repository;
    late FindTvByAddress find;

    setUp(() {
      repository = FakeConnectionRepository();
      find = FindTvByAddress(repository);
    });

    test('uses the default port when none is given', () async {
      await find('192.168.1.20');
      expect(repository.probed, ('192.168.1.20', WakelistProtocol.httpPort));
    });

    test('accepts an explicit port', () async {
      await find(' 10.0.0.5:8080 ');
      expect(repository.probed, ('10.0.0.5', 8080));
    });

    test('rejects garbage without calling the network', () async {
      final result = await find('not an address!');
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(repository.probed, isNull);
    });
  });

  group('AlarmsCubit', () {
    const alarm = Alarm(id: 'a', hour: 7, minute: 0);
    late FakeAlarmRepository repository;

    AlarmsCubit build() => AlarmsCubit(
      getAlarms: GetAlarms(repository),
      setAlarmEnabled: SetAlarmEnabled(repository),
      deleteAlarm: DeleteAlarm(repository),
    );

    setUp(() => repository = FakeAlarmRepository()..alarms = [alarm]);

    blocTest<AlarmsCubit, AlarmsState>(
      'toggle is optimistic',
      build: build,
      act: (cubit) async {
        await cubit.load();
        await cubit.setEnabled(alarm, false);
      },
      skip: 1,
      expect: () => [
        AlarmsState(
          status: AlarmsStatus.ready,
          alarms: [alarm.copyWith(enabled: false)],
        ),
      ],
    );

    blocTest<AlarmsCubit, AlarmsState>(
      'toggle rolls back and reports when the TV rejects it',
      build: () {
        repository.updateFailure = const NetworkFailure();
        return build();
      },
      act: (cubit) async {
        await cubit.load();
        await cubit.setEnabled(alarm, false);
      },
      skip: 2,
      expect: () => [
        AlarmsState(
          status: AlarmsStatus.ready,
          alarms: const [alarm],
          message: const NetworkFailure().message,
        ),
      ],
    );
  });

  group('PairCubit', () {
    const tv = DiscoveredTv(id: 'tv', name: 'TV', host: '10.0.0.2', port: 1);
    late FakeConnectionRepository repository;

    setUp(() => repository = FakeConnectionRepository()..acceptedOtp = '48291');

    blocTest<PairCubit, PairState>(
      'succeeds with the right code',
      build: () => PairCubit(pairWithTv: PairWithTv(repository), tv: tv),
      act: (cubit) => cubit.submit('48291'),
      expect: () => [
        const PairState(status: PairStatus.submitting),
        isA<PairState>()
            .having((s) => s.status, 'status', PairStatus.success)
            .having((s) => s.session?.token, 'token', 't'),
      ],
    );

    blocTest<PairCubit, PairState>(
      'reports a wrong code and bumps the attempt counter',
      build: () => PairCubit(pairWithTv: PairWithTv(repository), tv: tv),
      act: (cubit) => cubit.submit('11111'),
      expect: () => [
        const PairState(status: PairStatus.submitting),
        const PairState(
          status: PairStatus.failure,
          message: 'Wrong code.',
          attempt: 1,
        ),
      ],
    );

    blocTest<PairCubit, PairState>(
      'validates the code length locally',
      build: () => PairCubit(pairWithTv: PairWithTv(repository), tv: tv),
      act: (cubit) => cubit.submit('123'),
      expect: () => [
        const PairState(status: PairStatus.submitting),
        isA<PairState>().having((s) => s.status, 'status', PairStatus.failure),
      ],
    );
  });
}
