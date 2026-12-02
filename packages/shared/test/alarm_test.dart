import 'package:shared/shared.dart';
import 'package:test/test.dart';

void main() {
  // 2026-10-05 is a Monday.
  final mondayMorning = DateTime(2026, 10, 5, 6, 0);

  Alarm alarm({int hour = 7, int minute = 0, Set<Weekday> days = const {}}) =>
      Alarm(id: 'a', hour: hour, minute: minute, days: days);

  group('Alarm.nextOccurrence', () {
    test('one-time alarm later today rings today', () {
      expect(alarm().nextOccurrence(mondayMorning), DateTime(2026, 10, 5, 7));
    });

    test('one-time alarm earlier today rings tomorrow', () {
      expect(
        alarm(hour: 5).nextOccurrence(mondayMorning),
        DateTime(2026, 10, 6, 5),
      );
    });

    test('exact current minute is not considered upcoming', () {
      expect(
        alarm(hour: 6).nextOccurrence(mondayMorning),
        DateTime(2026, 10, 6, 6),
      );
    });

    test('weekday alarm on friday evening skips the weekend', () {
      final fridayEvening = DateTime(2026, 10, 9, 20);
      expect(
        alarm(days: Weekday.workdays).nextOccurrence(fridayEvening),
        DateTime(2026, 10, 12, 7),
      );
    });

    test('weekly alarm whose slot passed today rings next week', () {
      expect(
        alarm(hour: 5, days: {Weekday.monday}).nextOccurrence(mondayMorning),
        DateTime(2026, 10, 12, 5),
      );
    });

    test('crosses month and year boundaries', () {
      expect(
        alarm(hour: 6).nextOccurrence(DateTime(2026, 12, 31, 23)),
        DateTime(2027, 1, 1, 6),
      );
    });
  });

  group('findNextAlarm', () {
    test('ignores disabled alarms and picks the earliest', () {
      final alarms = [
        alarm(hour: 9).copyWith(id: 'late'),
        alarm(hour: 6, minute: 30).copyWith(id: 'off', enabled: false),
        alarm(hour: 6, minute: 45).copyWith(id: 'early'),
      ];
      final next = findNextAlarm(alarms, mondayMorning)!;
      expect(next.alarm.id, 'early');
      expect(next.at, DateTime(2026, 10, 5, 6, 45));
    });

    test('returns null without enabled alarms', () {
      expect(findNextAlarm(const [], mondayMorning), isNull);
    });
  });

  group('Alarm', () {
    test('json round trip', () {
      final original = Alarm(
        id: 'x',
        label: 'Gym',
        hour: 5,
        minute: 30,
        days: {Weekday.sunday, Weekday.monday},
        enabled: false,
      );
      expect(Alarm.fromJson(original.toJson()), original);
      expect(original.toJson()['days'], [1, 7]);
    });

    test('repeat labels', () {
      expect(alarm().repeatLabel, 'Once');
      expect(alarm(days: Weekday.everyDay).repeatLabel, 'Every day');
      expect(alarm(days: Weekday.workdays).repeatLabel, 'Weekdays');
      expect(alarm(days: Weekday.weekend).repeatLabel, 'Weekends');
      expect(
        alarm(days: {Weekday.friday, Weekday.monday}).repeatLabel,
        'Mon, Fri',
      );
    });

    test('validation', () {
      expect(alarm().validate(), isNull);
      expect(alarm(hour: 24).validate(), isA<ValidationFailure>());
      expect(alarm(minute: -1).validate(), isA<ValidationFailure>());
    });
  });

  test('IdGenerator.numericCode has the requested length', () {
    for (var i = 0; i < 200; i++) {
      final code = IdGenerator.numericCode(5);
      expect(code, matches(RegExp(r'^[1-9]\d{4}$')));
    }
  });
}
