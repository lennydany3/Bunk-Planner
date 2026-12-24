/// A class that repeats every week.
class ClassSlot {
  const ClassSlot({
    required this.id,
    required this.subjectId,
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
    required this.addedAt,
    this.hours = 1,
  }) : assert(weekday >= 1 && weekday <= 7),
       assert(0 <= startMinute && startMinute < endMinute),
       assert(endMinute <= 24 * 60),
       assert(hours > 0);

  final int id;
  final int subjectId;

  /// 1 is Monday.
  final int weekday;

  /// Minutes after midnight.
  final int startMinute;
  final int endMinute;

  /// Periods it covers: 2 for a two hour lab.
  final int hours;

  /// Classes that ended before this are part of the starting numbers.
  final DateTime addedAt;

  ClassSlot copyWith({required DateTime addedAt}) => ClassSlot(
    id: id,
    subjectId: subjectId,
    weekday: weekday,
    startMinute: startMinute,
    endMinute: endMinute,
    hours: hours,
    addedAt: addedAt,
  );
}
