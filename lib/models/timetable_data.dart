import '../utils/attendance_calculator.dart';

/// One class today.
class TodayClass {
  const TodayClass({required this.time, required this.subject});

  /// As shown, for example `10:00`.
  final String time;
  final String subject;
}

/// A day later this week.
class ComingDay {
  const ComingDay({
    required this.name,
    required this.shortName,
    required this.hours,
  });

  final String name;
  final String shortName;

  /// Class hours per subject.
  final Map<String, int> hours;
}

/// Everything the screens need. Phase 4 fills this from the database.
class TimetableData {
  const TimetableData({
    required this.subjects,
    required this.weekday,
    required this.today,
    required this.comingDays,
    required this.semesterHours,
    required this.semesterEnds,
    required this.personName,
    required this.className,
  });

  static const empty = TimetableData(
    subjects: {},
    weekday: '',
    today: [],
    comingDays: [],
    semesterHours: 0,
    semesterEnds: '',
    personName: '',
    className: '',
  );

  final Map<String, SubjectHours> subjects;

  /// Short name of today, for example `Tue`.
  final String weekday;
  final List<TodayClass> today;
  final List<ComingDay> comingDays;
  final int semesterHours;
  final String semesterEnds;
  final String personName;
  final String className;
}
