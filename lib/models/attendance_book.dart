import 'class_record.dart';
import 'class_slot.dart';
import 'period.dart';
import 'subject.dart';

enum DayMark { dayOff, holiday }

/// Everything in the database, held in memory while the app runs.
class AttendanceBook {
  AttendanceBook({
    List<Subject> subjects = const [],
    List<ClassSlot> slots = const [],
    this.periods = const [],
    Map<String, ClassRecord>? records,
    Map<DateTime, DayMark>? dayMarks,
  }) : subjects = [...subjects],
       slots = [...slots],
       records = records ?? {},
       dayMarks = dayMarks ?? {};

  final List<Subject> subjects;
  final List<ClassSlot> slots;

  /// The rows of the grid. Empty if they were never entered.
  List<Period> periods;

  /// By record id.
  final Map<String, ClassRecord> records;

  /// Holidays, and days off that are still to come.
  final Map<DateTime, DayMark> dayMarks;

  Subject subject(int id) => subjects.firstWhere((s) => s.id == id);

  /// The shortest of its weekly classes.
  int usualHours(Subject subject) {
    int? least;
    for (final slot in slots) {
      if (slot.subjectId != subject.id) continue;
      if (least == null || slot.hours < least) least = slot.hours;
    }
    return least ?? subject.hoursPerClass;
  }

  bool isHoliday(DateTime date) => dayMarks[date] == DayMark.holiday;

  void apply(BookChange change) {
    for (final id in change.removedSubjects) {
      subjects.removeWhere((s) => s.id == id);
      slots.removeWhere((slot) => slot.subjectId == id);
      records.removeWhere((_, record) => record.subjectId == id);
    }
    for (final subject in change.subjects) {
      final i = subjects.indexWhere((s) => s.id == subject.id);
      i < 0 ? subjects.add(subject) : subjects[i] = subject;
    }
    slots.removeWhere((slot) => change.removedSlots.contains(slot.id));
    for (final slot in change.slots) {
      final i = slots.indexWhere((s) => s.id == slot.id);
      i < 0 ? slots.add(slot) : slots[i] = slot;
    }
    periods = change.periods ?? periods;
    change.removedRecords.forEach(records.remove);
    for (final record in change.records) {
      records[record.id] = record;
    }
    for (final record in change.caughtUp) {
      records.putIfAbsent(record.id, () => record);
    }
    change.removedMarks.forEach(dayMarks.remove);
    dayMarks.addAll(change.marks);
  }
}

/// Changes that are saved together or not at all.
class BookChange {
  const BookChange({
    this.subjects = const [],
    this.removedSubjects = const [],
    this.slots = const [],
    this.removedSlots = const [],
    this.periods,
    this.records = const [],
    this.caughtUp = const [],
    this.removedRecords = const [],
    this.marks = const {},
    this.removedMarks = const [],
  });

  /// New ones, or new versions of old ones. A subject that is removed takes
  /// its classes and records along.
  final List<Subject> subjects;
  final List<int> removedSubjects;
  final List<ClassSlot> slots;
  final List<int> removedSlots;

  /// Null leaves them as they are.
  final List<Period>? periods;

  /// New records, or new versions of old ones.
  final List<ClassRecord> records;

  /// Records nobody chose. They never replace one that is already there.
  final List<ClassRecord> caughtUp;
  final List<String> removedRecords;
  final Map<DateTime, DayMark> marks;
  final List<DateTime> removedMarks;

  bool get isEmpty =>
      subjects.isEmpty &&
      removedSubjects.isEmpty &&
      slots.isEmpty &&
      removedSlots.isEmpty &&
      periods == null &&
      records.isEmpty &&
      caughtUp.isEmpty &&
      removedRecords.isEmpty &&
      marks.isEmpty &&
      removedMarks.isEmpty;
}
