import 'package:bunk_planner/models/class_slot.dart';
import 'package:bunk_planner/models/period.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/models/timetable_setup.dart';

/// The week in the phase 6 screens: 28 classes from Monday to Friday.
const designPeriods = [
  Period(480, 530),
  Period(530, 580),
  Period(580, 630),
  Period(650, 700),
  Period(700, 750),
  Period(795, 840),
  Period(840, 885),
];

const _names = {
  'CN': 'Computer Networks',
  'DM': 'Discrete Mathematics',
  'ML': 'Machine Learning',
  'FLA': 'Formal Language and Automata',
  'PE': 'Artificial Neural Networks',
  'OE': 'Wearable Technology',
  'IAF': 'Indian Art Form',
  'CC': 'Community Connect',
  'LIB': 'Library',
};

// Day, first period, periods, subject.
const _week = [
  (1, 0, 1, 'CN'), (1, 1, 1, 'DM'), (1, 2, 1, 'ML'), (1, 3, 2, 'CN'), //
  (1, 5, 1, 'LIB'), (2, 0, 1, 'OE'), (2, 1, 1, 'ML'), (2, 2, 1, 'FLA'),
  (2, 3, 1, 'CN'), (2, 5, 1, 'PE'), (3, 0, 1, 'DM'), (3, 1, 1, 'FLA'),
  (3, 2, 1, 'CN'), (3, 3, 1, 'CC'), (3, 4, 1, 'ML'), (3, 5, 1, 'OE'),
  (4, 0, 1, 'PE'), (4, 1, 1, 'IAF'), (4, 2, 1, 'FLA'), (4, 3, 1, 'OE'),
  (4, 4, 1, 'DM'), (4, 5, 2, 'ML'), (5, 0, 1, 'FLA'), (5, 1, 1, 'ML'),
  (5, 2, 1, 'CN'), (5, 3, 1, 'PE'), (5, 4, 1, 'PE'), (5, 5, 1, 'DM'),
];

TimetableSetup designWeek(DateTime now) {
  final codes = _names.keys.toList();
  return TimetableSetup(
    subjects: [
      for (final (i, MapEntry(key: code, value: name))
          in _names.entries.indexed)
        Subject(
          id: i + 1,
          name: name,
          code: code,
          startAttended: 20,
          startHeld: 24,
        ),
    ],
    slots: [
      for (final (i, (day, first, periods, code)) in _week.indexed)
        ClassSlot(
          id: i + 1,
          subjectId: codes.indexOf(code) + 1,
          weekday: day,
          startMinute: designPeriods[first].startMinute,
          endMinute: designPeriods[first + periods - 1].endMinute,
          hours: periods,
          addedAt: now,
        ),
    ],
  );
}
