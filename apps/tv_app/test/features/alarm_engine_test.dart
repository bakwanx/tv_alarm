import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';
import 'package:tv_app/features/alarm_engine/domain/entities/ringing_session.dart';
import 'package:tv_app/features/alarm_engine/domain/services/alarm_engine.dart';

import '../helpers/fakes.dart';

void main() {
  // Monday 5 Oct 2026, two seconds before 07:00.
  final start = DateTime(2026, 10, 5, 6, 59, 58);

  late InMemoryAlarmRepository repository;
  late FakeAlarmScheduler scheduler;

  ({AlarmEngine engine, List<RingingSession?> rings}) setUpEngine(
    FakeAsync async,
    List<Alarm> alarms,
  ) {
    repository = InMemoryAlarmRepository(alarms);
    scheduler = FakeAlarmScheduler();
    final engine = AlarmEngine(
      alarmRepository: repository,
      scheduler: scheduler,
      clock: () => start.add(async.elapsed),
    );
    final rings = <RingingSession?>[];
    engine.watchRinging().skip(1).listen(rings.add);
    engine.start();
    async.flushMicrotasks();
    return (engine: engine, rings: rings);
  }

  const weekdayAlarm = Alarm(
    id: 'work',
    hour: 7,
    minute: 0,
    days: Weekday.workdays,
  );

  test('schedules the OS alarm and rings at the right time', () {
    fakeAsync((async) {
      final (:engine, :rings) = setUpEngine(async, [weekdayAlarm]);

      expect(scheduler.scheduled?.at, DateTime(2026, 10, 5, 7));
      expect(rings, isEmpty);

      async.elapse(const Duration(seconds: 3));

      expect(rings.single?.alarm.id, 'work');
      expect(scheduler.windowActive, isTrue);
      // Next occurrence is armed right away.
      expect(scheduler.scheduled?.at, DateTime(2026, 10, 6, 7));
      engine.dispose();
    });
  });

  test('OS trigger and in-app clock ring only once', () {
    fakeAsync((async) {
      final (:engine, :rings) = setUpEngine(async, [weekdayAlarm]);

      async.elapse(const Duration(seconds: 2));
      scheduler.fired.add('work');
      async.elapse(const Duration(seconds: 5));

      expect(rings, hasLength(1));
      engine.dispose();
    });
  });

  test('one-time alarm switches itself off after ringing', () {
    fakeAsync((async) {
      final (:engine, :rings) = setUpEngine(async, [
        const Alarm(id: 'once', hour: 7, minute: 0),
      ]);

      async.elapse(const Duration(seconds: 3));

      expect(rings.single?.alarm.id, 'once');
      Alarm? stored;
      repository.getAlarm('once').then((r) => stored = r.valueOrNull);
      async.flushMicrotasks();
      expect(stored?.enabled, isFalse);
      expect(scheduler.scheduled, isNull);
      engine.dispose();
    });
  });

  test('snooze rings the same alarm again later', () {
    fakeAsync((async) {
      final (:engine, :rings) = setUpEngine(async, [weekdayAlarm]);
      async.elapse(const Duration(seconds: 3));

      final snoozed = engine.snooze(const Duration(minutes: 10));
      expect(snoozed.valueOrNull?.isSnooze, isTrue);
      expect(engine.ringing, isNull);
      expect(scheduler.scheduled?.isSnooze, isTrue);

      async.elapse(const Duration(minutes: 10, seconds: 1));

      expect(rings.whereType<RingingSession>(), hasLength(2));
      expect(rings.last?.isSnooze, isTrue);
      engine.dispose();
    });
  });

  test('ignores an OS trigger for a disabled alarm', () {
    fakeAsync((async) {
      final (:engine, :rings) = setUpEngine(async, [
        weekdayAlarm.copyWith(enabled: false),
      ]);

      scheduler.fired.add('work');
      async.flushMicrotasks();

      expect(rings, isEmpty);
      engine.dispose();
    });
  });

  test('rings immediately when the app was launched by the alarm', () {
    fakeAsync((async) {
      repository = InMemoryAlarmRepository([weekdayAlarm]);
      scheduler = FakeAlarmScheduler()..launchAlarmId = 'work';
      final engine = AlarmEngine(
        alarmRepository: repository,
        scheduler: scheduler,
        clock: () => DateTime(2026, 10, 5, 7, 0, 1).add(async.elapsed),
      )..start();
      async.flushMicrotasks();

      expect(engine.ringing?.alarm.id, 'work');
      engine.dispose();
    });
  });

  test('auto-stops after the maximum ring duration', () {
    fakeAsync((async) {
      final (:engine, :rings) = setUpEngine(async, [weekdayAlarm]);
      async.elapse(const Duration(seconds: 3));
      expect(engine.ringing, isNotNull);

      async.elapse(AlarmEngine.maxRingDuration);

      expect(engine.ringing, isNull);
      expect(scheduler.windowActive, isFalse);
      engine.dispose();
    });
  });

  test('wake-up test rings later through the OS alarm', () {
    fakeAsync((async) {
      final (:engine, :rings) = setUpEngine(async, const []);

      final scheduled = engine.scheduleTest(const Duration(minutes: 2));
      expect(scheduler.scheduled?.alarm.id, AlarmEngine.testAlarmId);
      expect(scheduler.scheduled?.at, scheduled.at);
      expect(engine.upcoming, scheduled);

      async.elapse(const Duration(minutes: 2, seconds: 1));

      expect(rings.single?.isTest, isTrue);
      expect(scheduler.scheduled, isNull);
      engine.dispose();
    });
  });

  test('test alarm still rings if the app was killed while the TV was off', () {
    fakeAsync((async) {
      // Fresh process: nothing in memory, launched by the OS alarm.
      repository = InMemoryAlarmRepository();
      scheduler = FakeAlarmScheduler()..launchAlarmId = AlarmEngine.testAlarmId;
      final engine = AlarmEngine(
        alarmRepository: repository,
        scheduler: scheduler,
        clock: () => start.add(async.elapsed),
      )..start();
      async.flushMicrotasks();

      expect(engine.ringing?.isTest, isTrue);
      engine.dispose();
    });
  });
}
