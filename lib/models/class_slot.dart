/// A class that repeats every week.
class ClassSlot {
  const ClassSlot({
    required this.id,
    required this.subjectId,
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
    required this.addedAt,
  }) : assert(weekday >= 1 && weekday <= 7),
       assert(0 <= startMinute && startMinute < endMinute),
       assert(endMinute <= 24 * 60);

  final int id;
  final int subjectId;

  /// 1 is Monday.
  final int weekday;

  /// Minutes after midnight.
  final int startMinute;
  final int endMinute;

  /// Classes that ended before this are part of the starting numbers.
  final DateTime addedAt;

  ClassSlot copyWith({required DateTime addedAt}) => ClassSlot(
    id: id,
    subjectId: subjectId,
    weekday: weekday,
    startMinute: startMinute,
    endMinute: endMinute,
    addedAt: addedAt,
  );
}
