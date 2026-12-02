/// Day of week, numbered like [DateTime.weekday] (Monday = 1 ... Sunday = 7).
enum Weekday {
  monday(DateTime.monday, 'Monday', 'Mon'),
  tuesday(DateTime.tuesday, 'Tuesday', 'Tue'),
  wednesday(DateTime.wednesday, 'Wednesday', 'Wed'),
  thursday(DateTime.thursday, 'Thursday', 'Thu'),
  friday(DateTime.friday, 'Friday', 'Fri'),
  saturday(DateTime.saturday, 'Saturday', 'Sat'),
  sunday(DateTime.sunday, 'Sunday', 'Sun');

  const Weekday(this.isoValue, this.label, this.shortLabel);

  final int isoValue;
  final String label;
  final String shortLabel;

  /// Single-letter label for compact day pickers (M T W T F S S).
  String get initial => label.substring(0, 1);

  static Weekday fromIso(int value) =>
      values.firstWhere((day) => day.isoValue == value);

  static Weekday of(DateTime date) => fromIso(date.weekday);

  static const Set<Weekday> workdays = {
    monday,
    tuesday,
    wednesday,
    thursday,
    friday,
  };

  static const Set<Weekday> weekend = {saturday, sunday};

  static const Set<Weekday> everyDay = {...workdays, ...weekend};
}
