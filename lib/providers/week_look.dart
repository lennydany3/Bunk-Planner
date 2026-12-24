part of 'attendance_provider.dart';

/// The current week for looking at.
mixin _WeekLook on ChangeNotifier, _DaysOffChoice, _TodayMarks {
  /// All classes of this week, in order.
  List<WeekBlock> get week =>
      weekBlocks(_book, now: _now, semesterEnds: _settings.semesterEnds);

  /// Days of this week on which nothing takes place, 1 is Monday.
  Set<int> get holidaysThisWeek => {
    for (final date in weekOf(_today))
      if (_book.isHoliday(date)) date.weekday,
  };

  int get todayWeekday => _today.weekday;

  int get classCount => _book.slots.length;

  /// Up to Saturday or Sunday if there ever is a class.
  int get daysInWeek => _book.slots.fold(
    DateTime.friday,
    (last, slot) => slot.weekday > last ? slot.weekday : last,
  );

  /// The timetable for other people, without attendance. Null if it is empty.
  SharedTimetable? get sharedTimetable =>
      timetableOf(_book, className: _settings.className);

  /// The class to show first: the one in focus on Today, or else the next one.
  WeekBlock? firstOf(List<WeekBlock> week) {
    final id = focused?.recordId;
    return week.where((b) => b.recordId == id).firstOrNull ??
        week.where((b) => b.status == WeekStatus.coming).firstOrNull ??
        week.lastOrNull;
  }

  /// The answer for a class that is still to come, with its own hours.
  AttendanceResult resultForBlock(WeekBlock block) =>
      _resultOf(block.subject, hours: block.hours);

  /// How many of the coming classes in [week] can be skipped together. Null
  /// if there are none left.
  int? skipsIn(List<WeekBlock> week) {
    final coming = <int, List<int>>{};
    for (final b in week) {
      if (b.status == WeekStatus.coming) {
        coming.putIfAbsent(b.subject.id, () => []).add(b.hours);
      }
    }
    if (coming.isEmpty) return null;
    return mostSkips([
      for (final MapEntry(key: id, value: hours) in coming.entries)
        (schedule.hoursOf(_book, _book.subject(id)), hours),
    ], minimum: _settings.minimum);
  }
}
