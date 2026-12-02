import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared/shared.dart';

import '../../../alarms/domain/repositories/alarm_repository.dart';
import '../entities/ringing_session.dart';
import 'alarm_scheduler.dart';

/// The heart of the TV app: decides when an alarm rings.
///
/// Two independent triggers feed into [_handleDue] and are de-duplicated:
/// * the OS alarm ([AlarmScheduler]) which also works when the app is in the
///   background or the TV is idle, and
/// * an in-app wall-clock check every second, which keeps working even if
///   the OS alarm is delayed or the exact-alarm permission is missing.
class AlarmEngine {
  AlarmEngine({
    required AlarmRepository alarmRepository,
    required AlarmScheduler scheduler,
    DateTime Function()? clock,
  }) : _alarmRepository = alarmRepository,
       _scheduler = scheduler,
       _clock = clock ?? DateTime.now;

  static const testAlarmId = WakelistProtocol.testAlarmId;
  static const maxRingDuration = Duration(minutes: 60);
  static const minSnooze = Duration(minutes: 1);
  static const maxSnooze = Duration(minutes: 60);
  static const _dedupeWindow = Duration(minutes: 2);

  final AlarmRepository _alarmRepository;
  final AlarmScheduler _scheduler;
  final DateTime Function() _clock;

  final _ringingController = StreamController<RingingSession?>.broadcast();
  final _upcomingController = StreamController<UpcomingAlarm?>.broadcast();

  List<Alarm> _alarms = const [];
  UpcomingAlarm? _upcoming;

  /// A one-off ring: a snooze or a scheduled wake-up test.
  UpcomingAlarm? _oneOff;
  RingingSession? _ringing;
  String? _lastFiredId;
  DateTime? _lastFiredAt;
  String? _lastScheduledKey;

  Timer? _ticker;
  Timer? _autoStop;
  StreamSubscription<List<Alarm>>? _alarmsSub;
  StreamSubscription<String>? _firedSub;
  bool _started = false;

  RingingSession? get ringing => _ringing;
  UpcomingAlarm? get upcoming => _upcoming;

  /// Emits the current ringing session (or null) and every change after.
  Stream<RingingSession?> watchRinging() async* {
    yield _ringing;
    yield* _ringingController.stream;
  }

  /// Emits the next alarm (including snoozes) and every change after.
  Stream<UpcomingAlarm?> watchUpcoming() async* {
    yield _upcoming;
    yield* _upcomingController.stream;
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;

    _firedSub = _scheduler.firedAlarms.listen(_handleDue);
    _alarmsSub = _alarmRepository.watchAlarms().listen(
      _onAlarmsChanged,
      onError: (Object e) => debugPrint('AlarmEngine: $e'),
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _checkDue());

    final launchAlarmId = await _scheduler.consumeLaunchAlarm();
    if (launchAlarmId != null) await _handleDue(launchAlarmId);
  }

  /// Rings immediately with a synthetic alarm, to preview the playlist.
  void triggerTest() {
    final now = _clock();
    _startRinging(
      RingingSession(alarm: _testAlarm(now), startedAt: now, isTest: true),
    );
  }

  /// Rings the test alarm after [delay] through the same OS alarm path as a
  /// real alarm, so you can turn the TV off and check that it wakes up.
  UpcomingAlarm scheduleTest(Duration delay) {
    final at = _clock().add(delay);
    final pending = UpcomingAlarm(
      alarm: _testAlarm(at),
      at: at,
      isSnooze: true,
    );
    _oneOff = pending;
    if (_lastFiredId == testAlarmId) _lastFiredId = null;
    _reschedule();
    return pending;
  }

  static Alarm _testAlarm(DateTime at) => Alarm(
    id: testAlarmId,
    hour: at.hour,
    minute: at.minute,
    label: 'Test alarm',
  );

  void stop() {
    if (_ringing == null) return;
    _ringing = null;
    _autoStop?.cancel();
    _ringingController.add(null);
    unawaited(_scheduler.setAlarmWindowActive(false));
  }

  Result<UpcomingAlarm> snooze(Duration duration) {
    final session = _ringing;
    if (session == null) {
      return const Result.err(ValidationFailure('No alarm is ringing.'));
    }
    final clamped = Duration(
      seconds: duration.inSeconds.clamp(
        minSnooze.inSeconds,
        maxSnooze.inSeconds,
      ),
    );
    final snoozed = UpcomingAlarm(
      alarm: session.alarm,
      at: _clock().add(clamped),
      isSnooze: true,
    );
    _oneOff = snoozed;
    // The snooze must be able to ring the same alarm again.
    _lastFiredId = null;
    stop();
    _reschedule();
    return Result.ok(snoozed);
  }

  void _onAlarmsChanged(List<Alarm> alarms) {
    _alarms = alarms;
    final oneOffId = _oneOff?.alarm.id;
    if (oneOffId != null &&
        oneOffId != testAlarmId &&
        !alarms.any((a) => a.id == oneOffId)) {
      _oneOff = null; // The snoozed alarm was deleted.
    }
    _reschedule();
  }

  void _checkDue() {
    final upcoming = _upcoming;
    if (upcoming != null && !_clock().isBefore(upcoming.at)) {
      unawaited(_handleDue(upcoming.alarm.id));
    }
  }

  Future<void> _handleDue(String alarmId) async {
    final now = _clock();
    final lastAt = _lastFiredAt;
    if (_lastFiredId == alarmId &&
        lastAt != null &&
        now.difference(lastAt) < _dedupeWindow) {
      return; // Already handled via the other trigger.
    }
    // Claim synchronously so concurrent triggers are ignored.
    _lastFiredId = alarmId;
    _lastFiredAt = now;

    final oneOff = _oneOff;
    final isOneOff = oneOff != null && oneOff.alarm.id == alarmId;
    if (isOneOff) _oneOff = null;
    final isTest = alarmId == testAlarmId;

    final stored = isTest
        ? null
        : (await _alarmRepository.getAlarm(alarmId)).valueOrNull;
    // The test alarm lives only in memory; if Android killed the app while
    // the TV was off, ring it anyway when the OS alarm comes in.
    final alarm =
        stored ??
        (isOneOff ? oneOff.alarm : null) ??
        (isTest ? _testAlarm(now) : null);
    final isSnooze = isOneOff && !isTest;

    if (alarm != null && (alarm.enabled || isOneOff || isTest)) {
      _startRinging(
        RingingSession(
          alarm: alarm,
          startedAt: now,
          isSnooze: isSnooze,
          isTest: isTest,
        ),
      );
      if (stored != null && !stored.isRepeating && !isOneOff) {
        // One-time alarms switch themselves off after ringing.
        await _alarmRepository.saveAlarm(stored.copyWith(enabled: false));
      }
    }
    _reschedule();
  }

  void _startRinging(RingingSession session) {
    _ringing = session;
    _ringingController.add(session);
    unawaited(_scheduler.setAlarmWindowActive(true));
    _autoStop?.cancel();
    _autoStop = Timer(maxRingDuration, stop);
  }

  void _reschedule() {
    final now = _clock();
    var next = findNextAlarm(_alarms, now);
    final oneOff = _oneOff;
    if (oneOff != null && (next == null || oneOff.at.isBefore(next.at))) {
      next = oneOff;
    }

    if (next != _upcoming) {
      _upcoming = next;
      _upcomingController.add(next);
    }

    final key = next == null
        ? null
        : '${next.alarm.id}@${next.at.millisecondsSinceEpoch}';
    if (key == _lastScheduledKey) return;
    _lastScheduledKey = key;
    if (next == null) {
      unawaited(_scheduler.cancel());
    } else {
      unawaited(_scheduler.schedule(next));
    }
  }

  Future<void> dispose() async {
    _ticker?.cancel();
    _autoStop?.cancel();
    await _alarmsSub?.cancel();
    await _firedSub?.cancel();
    await _ringingController.close();
    await _upcomingController.close();
  }
}
