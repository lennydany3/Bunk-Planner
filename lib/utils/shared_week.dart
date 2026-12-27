/// A timetable that someone shared, ready to be checked. Pure functions.
library;

import '../models/period.dart';
import '../models/shared_timetable.dart';
import '../models/subject.dart';
import '../models/week_class.dart';
import 'day_periods.dart';
import 'photo_week.dart';
import 'printed_subjects.dart';
import 'subject_code.dart';
import 'week_draft.dart';

/// Subjects that are already in the app keep their id, and so their
/// attendance.
PhotoWeek weekOfShared(
  SharedTimetable shared, {
  List<Subject> existing = const [],
}) {
  final added = <Subject>[];
  final ids = [
    for (final s in shared.subjects) _idFor(s.code, s.name, existing, added),
  ];
  final periods = shared.periods.isNotEmpty
      ? shared.periods
      : periodsFromClasses([
          for (final c in shared.classes)
            (
              startMinute: c.time.startMinute,
              endMinute: c.time.endMinute,
              hours: 1,
            ),
        ]);
  return PhotoWeek(
    className: shared.className,
    draft: WeekDraft(
      periods: periods,
      newSubjects: added,
      classes: [
        for (final c in shared.classes)
          WeekClass(
            subjectId: ids[c.subject],
            weekday: c.weekday,
            startMinute: c.time.startMinute,
            endMinute: c.time.endMinute,
            hours: _hoursOf(c.time, periods),
          ),
      ],
    ),
  );
}

/// With a name, only the name counts: a friend's PE can be another elective.
int _idFor(
  String code,
  String name,
  List<Subject> existing,
  List<Subject> added,
) {
  for (final s in [...existing, ...added]) {
    final isSame = name.isEmpty
        ? textKey(s.code) == textKey(code)
        : textKey(s.name) == textKey(name);
    if (isSame) return s.id;
  }
  final id = nextNewId(added);
  final full = name.isEmpty ? code : name;
  added.add(
    Subject(
      id: id,
      name: full,
      code: uniqueCode(
        shortCode(code, full),
        [...existing, ...added].map((s) => s.code),
      ),
    ),
  );
  return id;
}

/// The link does not say how many hours a class counts, so it is the number of
/// periods it covers.
int _hoursOf(Period time, List<Period> periods) {
  final first = periods.indexWhere((p) => p.startMinute == time.startMinute);
  final last = periods.indexWhere((p) => p.endMinute == time.endMinute);
  if (first >= 0 && last >= first) return last - first + 1;
  final usual = DayTimes.closestTo(periods).length;
  return (time.length / usual).round().clamp(1, DayTimes.mostClasses);
}
