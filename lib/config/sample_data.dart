import '../models/class_slot.dart';
import '../models/subject.dart';
import '../models/timetable_setup.dart';
import '../utils/dates.dart';

/// The example from the design. For debug builds and tests only.
///
/// The design starts on a Tuesday. Here that is always the day of [now], so
/// there is something to see on any day.
TimetableSetup sampleTimetable(DateTime now) {
  final today = dateOf(now);
  // Days after today, subject, start and length in minutes.
  const classes = [
    (0, 1, 10 * 60, 60),
    (0, 2, 11 * 60, 60),
    (0, 3, 13 * 60, 60),
    (0, 4, 14 * 60, 120),
    (1, 1, 9 * 60, 60),
    (1, 2, 10 * 60, 60),
    (1, 3, 11 * 60, 60),
    (1, 5, 13 * 60, 60),
    (2, 1, 9 * 60, 60),
    (2, 2, 10 * 60, 60),
    (2, 5, 11 * 60, 60),
    (3, 1, 9 * 60, 60),
    (3, 2, 10 * 60, 60),
    (3, 2, 11 * 60, 60),
    (3, 4, 13 * 60, 120),
  ];
  return TimetableSetup(
    subjects: const [
      Subject(
        id: 1,
        name: 'DBMS',
        code: 'DBMS',
        startAttended: 39,
        startHeld: 49,
      ),
      Subject(
        id: 2,
        name: 'Maths',
        code: 'Maths',
        startAttended: 31,
        startHeld: 40,
      ),
      Subject(id: 3, name: 'OS', code: 'OS', startAttended: 35, startHeld: 48),
      Subject(
        id: 4,
        name: 'ML Lab',
        code: 'ML',
        startAttended: 30,
        startHeld: 36,
        hoursPerClass: 2,
      ),
      Subject(
        id: 5,
        name: 'Networks',
        code: 'Netw',
        startAttended: 44,
        startHeld: 50,
      ),
    ],
    slots: [
      for (final (i, (day, subject, start, length)) in classes.indexed)
        ClassSlot(
          id: i + 1,
          subjectId: subject,
          weekday: addDays(today, day).weekday,
          startMinute: start,
          endMinute: start + length,
          hours: length ~/ 60,
          addedAt: now,
        ),
    ],
    // Makes the 320 hours of the design: 223 so far and 97 to come.
    semesterEnds: addDays(today, 37),
    personName: 'Arun K',
    className: 'CSE-A',
  );
}
