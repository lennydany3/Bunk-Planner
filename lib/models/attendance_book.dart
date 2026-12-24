import 'class_record.dart';
import 'class_slot.dart';
import 'subject.dart';

enum DayMark { dayOff, holiday }

/// Everything in the database, held in memory while the app runs.
class AttendanceBook {
  AttendanceBook({
    this.subjects = const [],
    this.slots = const [],
    Map<String, ClassRecord>? records,
    Map<DateTime, DayMark>? dayMarks,
  }) : records = records ?? {},
       dayMarks = dayMarks ?? {};

  final List<Subject> subjects;
  final List<ClassSlot> slots;

  /// By record id.
  final Map<String, ClassRecord> records;

  /// Holidays, and days off that are still to come.
  final Map<DateTime, DayMark> dayMarks;

  Subject subject(int id) => subjects.firstWhere((s) => s.id == id);

  bool isHoliday(DateTime date) => dayMarks[date] == DayMark.holiday;

  void apply(BookChange change) {
    change.removedRecords.forEach(records.remove);
    for (final record in change.records) {
      records[record.id] = record;
    }
    change.removedMarks.forEach(dayMarks.remove);
    dayMarks.addAll(change.marks);
  }
}

/// Changes that are saved together or not at all.
class BookChange {
  const BookChange({
    this.records = const [],
    this.removedRecords = const [],
    this.marks = const {},
    this.removedMarks = const [],
  });

  /// New records, or new versions of old ones.
  final List<ClassRecord> records;
  final List<String> removedRecords;
  final Map<DateTime, DayMark> marks;
  final List<DateTime> removedMarks;

  bool get isEmpty =>
      records.isEmpty &&
      removedRecords.isEmpty &&
      marks.isEmpty &&
      removedMarks.isEmpty;
}
