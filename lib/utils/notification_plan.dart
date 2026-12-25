/// Which notifications there are and what they say. Pure functions.
library;

import '../models/attendance_book.dart';
import '../models/class_record.dart';
import 'attendance_calculator.dart';
import 'class_schedule.dart';
import 'dates.dart';

/// "CN just ended. Did you go?"
typedef Question = ({int id, DateTime moment, String recordId, String code});

/// How far ahead questions are planned.
const daysOfQuestions = 7;

/// Fits the 32 bits that Android has. Slot ids stay far below a million.
int questionId(DateTime date, int slotId) =>
    date.difference(DateTime.utc(1970)).inDays % 2000 * 1000000 + slotId;

/// Above all question ids.
int lowWarningId(int subjectId) => 2000000000 + subjectId;

/// One question per class that ends in the next 7 days, at that moment. None
/// for holidays, days off and classes that are already marked.
List<Question> questionsToAsk(
  AttendanceBook book, {
  required DateTime now,
  DateTime? semesterEnds,
}) {
  final today = dateOf(now);
  final last = momentOn(
    addDays(today, daysOfQuestions),
    now.hour * 60 + now.minute,
  );
  return [
    for (var i = 0; i <= daysOfQuestions; i++)
      if (addDays(today, i) case final date
          when book.dayMarks[date] != DayMark.dayOff)
        for (final slot in slotsOn(book, date, semesterEnds: semesterEnds))
          if (momentOn(date, slot.endMinute) case final moment
              when moment.isAfter(now) &&
                  !moment.isAfter(last) &&
                  !book.records.containsKey(slotRecordId(date, slot.id)))
            (
              id: questionId(date, slot.id),
              moment: moment,
              recordId: slotRecordId(date, slot.id),
              code: book.subject(slot.subjectId).code,
            ),
  ]..sort((a, b) => a.moment.compareTo(b.moment));
}

/// Whether a question about a class that ended may still appear or stay on
/// screen. A class that only counts as attended by itself was not answered.
bool isStillAsked(
  AttendanceBook book,
  String recordId, {
  required DateTime now,
  DateTime? semesterEnds,
}) {
  final found = classOf(book, recordId, semesterEnds: semesterEnds);
  final record = book.records[recordId];
  return found != null &&
      !momentOn(found.date, found.slot.endMinute).isAfter(now) &&
      (record == null ||
          record.status == ClassStatus.attended && !record.isAnswered);
}

/// Title and text for a subject that a skip took from [before] to [after].
/// Null if it did not just drop to 1 or 0 skips.
({String title, String text})? lowWarning(
  String code,
  AttendanceResult before,
  AttendanceResult after,
) {
  if (after.skipsLeft >= before.skipsLeft) return null;
  return switch (after.skipsLeft) {
    1 => (
      title: 'One skip left in $code',
      text: 'After that, every class counts.',
    ),
    0 when after.isSafe => (
      title: 'Go to $code',
      text: "No skips left. Don't miss the next one.",
    ),
    0 => (
      title: 'Go to $code',
      text: 'No skips left. Attend the next ${after.classesNeeded}.',
    ),
    _ => null,
  };
}
