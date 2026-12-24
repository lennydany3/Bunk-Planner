import 'class_slot.dart';
import 'subject.dart';

/// A whole timetable, entered at once.
class TimetableSetup {
  const TimetableSetup({
    required this.subjects,
    required this.slots,
    this.semesterEnds,
    this.personName = '',
    this.className = '',
  });

  final List<Subject> subjects;
  final List<ClassSlot> slots;
  final DateTime? semesterEnds;
  final String personName;
  final String className;
}
