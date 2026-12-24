import '../models/timetable_data.dart';
import '../utils/attendance_calculator.dart';

/// The example from the design. For debug builds and tests only.
const sampleData = TimetableData(
  subjects: {
    'DBMS': SubjectHours(attended: 39, held: 49),
    'Maths': SubjectHours(attended: 31, held: 40),
    'OS': SubjectHours(attended: 35, held: 48),
    'ML Lab': SubjectHours(attended: 30, held: 36, hoursPerClass: 2),
    'Networks': SubjectHours(attended: 44, held: 50),
  },
  weekday: 'Tue',
  today: [
    TodayClass(time: '10:00', subject: 'DBMS'),
    TodayClass(time: '11:00', subject: 'Maths'),
    TodayClass(time: '1:00', subject: 'OS'),
    TodayClass(time: '2:00', subject: 'ML Lab'),
  ],
  comingDays: [
    ComingDay(
      name: 'Wednesday',
      shortName: 'Wed',
      hours: {'DBMS': 1, 'Maths': 1, 'OS': 1, 'Networks': 1},
    ),
    ComingDay(
      name: 'Thursday',
      shortName: 'Thu',
      hours: {'DBMS': 1, 'Maths': 1, 'Networks': 1},
    ),
    ComingDay(
      name: 'Friday',
      shortName: 'Fri',
      hours: {'DBMS': 1, 'Maths': 2, 'ML Lab': 2},
    ),
  ],
  semesterHours: 320,
  semesterEnds: '30 Apr',
  personName: 'Arun K',
  className: 'CSE-A',
);
