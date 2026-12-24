import '../models/attendance_book.dart';
import '../models/period.dart';
import '../models/shared_timetable.dart';
import 'week_draft.dart';

/// The classes of [book] without attendance. Null if there are none.
SharedTimetable? timetableOf(AttendanceBook book, {String className = ''}) {
  if (book.slots.isEmpty) return null;
  final used = {for (final slot in book.slots) slot.subjectId};
  final subjects = book.subjects.where((s) => used.contains(s.id)).toList();
  return SharedTimetable(
    className: className,
    periods: WeekDraft.of(slots: book.slots, periods: book.periods).periods,
    subjects: [for (final s in subjects) (code: s.code, name: s.name)],
    classes: [
      for (final slot in book.slots)
        (
          subject: subjects.indexWhere((s) => s.id == slot.subjectId),
          weekday: slot.weekday,
          time: Period(slot.startMinute, slot.endMinute),
        ),
    ],
  );
}
