/// Which classes happen when, and which of them count. Pure functions.
library;

import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/class_slot.dart';
import '../models/subject.dart';
import 'attendance_calculator.dart';
import 'dates.dart';

String slotRecordId(DateTime date, int slotId) => '${dateKey(date)}/$slotId';

/// The weekly classes that take place on [date], earliest first. Holidays and
/// days after the semester have none.
List<ClassSlot> slotsOn(
  AttendanceBook book,
  DateTime date, {
  DateTime? semesterEnds,
}) {
  if (book.isHoliday(date)) return const [];
  if (semesterEnds != null && date.isAfter(semesterEnds)) return const [];
  return book.slots.where((slot) => slot.weekday == date.weekday).toList()
    ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
}

/// Whether the class ended after it was added to the timetable. If not, the
/// starting numbers already include it.
bool _isTracked(ClassSlot slot, DateTime date) =>
    momentOn(date, slot.endMinute).isAfter(slot.addedAt);

/// Whether the class on [date] is over and counts unless it was cancelled.
bool isHeld(ClassSlot slot, DateTime date, DateTime now) =>
    _isTracked(slot, date) && !momentOn(date, slot.endMinute).isAfter(now);

ClassRecord recordFor(
  ClassSlot slot,
  DateTime date,
  ClassStatus status, {
  bool isAnswered = false,
}) => ClassRecord(
  id: slotRecordId(date, slot.id),
  subjectId: slot.subjectId,
  date: date,
  hours: slot.hours,
  status: status,
  slotId: slot.id,
  startMinute: slot.startMinute,
  endMinute: slot.endMinute,
  isAnswered: isAnswered,
);

/// The user's answer for one class by its record id, for the app and for the
/// buttons on a notification. Null if the class does not take place any more.
BookChange? markClass(
  AttendanceBook book,
  String recordId,
  ClassStatus status, {
  DateTime? semesterEnds,
}) {
  final found = classOf(book, recordId, semesterEnds: semesterEnds);
  if (found == null) return null;
  return BookChange(
    records: [recordFor(found.slot, found.date, status, isAnswered: true)],
  );
}

/// The weekly class and day of a record id. Null if there is none.
({ClassSlot slot, DateTime date})? classOf(
  AttendanceBook book,
  String recordId, {
  DateTime? semesterEnds,
}) {
  final [key, ...] = recordId.split('/');
  final date = DateTime.tryParse('${key}T00:00:00Z');
  if (date == null) return null;
  for (final slot in slotsOn(book, date, semesterEnds: semesterEnds)) {
    if (slotRecordId(date, slot.id) == recordId) {
      return (slot: slot, date: date);
    }
  }
  return null;
}

/// Records that are missing at [now], also for days the app was not opened.
///
/// Classes that ended count as attended. On a saved day off all classes count
/// as skipped from the start of the day, and the mark is used up. That way
/// each of them can still be undone.
BookChange catchUp(
  AttendanceBook book, {
  required DateTime now,
  DateTime? semesterEnds,
}) {
  final records = <ClassRecord>[];
  final usedDaysOff = <DateTime>[];
  final today = dateOf(now);

  DateTime? first;
  for (final slot in book.slots) {
    final added = dateOf(slot.addedAt);
    if (first == null || added.isBefore(first)) first = added;
  }
  if (first == null) return const BookChange();

  for (var date = first; !date.isAfter(today); date = addDays(date, 1)) {
    final isDayOff = book.dayMarks[date] == DayMark.dayOff;
    if (isDayOff) usedDaysOff.add(date);
    for (final slot in slotsOn(book, date, semesterEnds: semesterEnds)) {
      if (book.records.containsKey(slotRecordId(date, slot.id))) continue;
      if (isDayOff && _isTracked(slot, date)) {
        records.add(recordFor(slot, date, ClassStatus.skipped));
      } else if (isHeld(slot, date, now)) {
        records.add(recordFor(slot, date, ClassStatus.attended));
      }
    }
  }
  return BookChange(caughtUp: records, removedMarks: usedDaysOff);
}

/// When the next class ends or the next day starts.
DateTime nextChange(AttendanceBook book, DateTime now) {
  final today = dateOf(now);
  var next = momentOn(addDays(today, 1), 0);
  for (final slot in slotsOn(book, today)) {
    final end = momentOn(today, slot.endMinute);
    if (end.isAfter(now) && end.isBefore(next)) next = end;
  }
  return next;
}

/// Whether [record] counts as held. Cancelled classes and holidays do not.
bool counts(AttendanceBook book, ClassRecord record) =>
    record.status != ClassStatus.cancelled &&
    !(record.slotId != null && book.isHoliday(record.date));

/// Starting numbers plus class records, leaving out the record [except].
SubjectHours hoursOf(AttendanceBook book, Subject subject, {String? except}) {
  var attended = subject.startAttended, held = subject.startHeld;
  for (final record in book.records.values) {
    if (record.subjectId != subject.id || record.id == except) continue;
    if (!counts(book, record)) continue;
    held += record.hours;
    if (record.status.isPresent) attended += record.hours;
  }
  return SubjectHours(
    attended: attended,
    held: held,
    hoursPerClass: book.usualHours(subject),
  );
}

/// The hours of each class on [date] that is neither over nor recorded, by
/// subject name.
Map<String, List<int>> hoursToCome(
  AttendanceBook book,
  DateTime date, {
  required DateTime now,
  DateTime? semesterEnds,
}) {
  final hours = <String, List<int>>{};
  for (final slot in slotsOn(book, date, semesterEnds: semesterEnds)) {
    if (!momentOn(date, slot.endMinute).isAfter(now)) continue;
    if (book.records.containsKey(slotRecordId(date, slot.id))) continue;
    final subject = book.subject(slot.subjectId);
    hours.putIfAbsent(subject.name, () => []).add(slot.hours);
  }
  return hours;
}

/// Days with classes after today: the rest of this week, or all of next week
/// once this one has none left.
({List<DateTime> days, bool nextWeek}) comingClassDays(
  AttendanceBook book, {
  required DateTime today,
  DateTime? semesterEnds,
}) {
  List<DateTime> between(int from, int to) => [
    for (var i = from; i <= to; i++)
      if (addDays(today, i) case final date
          when slotsOn(book, date, semesterEnds: semesterEnds).isNotEmpty)
        date,
  ];
  final untilSunday = 7 - today.weekday;
  final thisWeek = between(1, untilSunday);
  if (thisWeek.isNotEmpty) return (days: thisWeek, nextWeek: false);
  final days = between(untilSunday + 1, untilSunday + 7);
  return (days: days, nextWeek: days.isNotEmpty);
}
