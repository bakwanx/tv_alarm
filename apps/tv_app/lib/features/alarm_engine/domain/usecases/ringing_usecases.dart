import 'package:shared/shared.dart';

import '../entities/ringing_session.dart';
import '../services/alarm_engine.dart';

class WatchRinging {
  const WatchRinging(this._engine);

  final AlarmEngine _engine;

  Stream<RingingSession?> call() => _engine.watchRinging();
}

class WatchUpcomingAlarm {
  const WatchUpcomingAlarm(this._engine);

  final AlarmEngine _engine;

  Stream<UpcomingAlarm?> call() => _engine.watchUpcoming();
}

class TriggerTestAlarm {
  const TriggerTestAlarm(this._engine);

  static const minDelay = Duration(seconds: 10);
  static const maxDelay = Duration(hours: 1);

  final AlarmEngine _engine;

  /// Rings now, or after [delay] (to test waking the TV from standby).
  UpcomingAlarm? call({Duration? delay}) {
    if (delay == null || delay <= Duration.zero) {
      _engine.triggerTest();
      return null;
    }
    final clamped = Duration(
      seconds: delay.inSeconds.clamp(minDelay.inSeconds, maxDelay.inSeconds),
    );
    return _engine.scheduleTest(clamped);
  }
}

class StopRinging {
  const StopRinging(this._engine);

  final AlarmEngine _engine;

  /// Returns false when nothing was ringing.
  bool call() {
    final wasRinging = _engine.ringing != null;
    _engine.stop();
    return wasRinging;
  }
}

class SnoozeRinging {
  const SnoozeRinging(this._engine);

  static const defaultDuration = Duration(minutes: 10);

  final AlarmEngine _engine;

  Result<UpcomingAlarm> call([Duration duration = defaultDuration]) =>
      _engine.snooze(duration);
}
