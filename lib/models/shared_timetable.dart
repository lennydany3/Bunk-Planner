import 'period.dart';

/// One weekly class. [subject] is a place in [SharedTimetable.subjects].
typedef SharedClass = ({int subject, int weekday, Period time});

/// What other people get to see: the classes, and nothing about attendance.
class SharedTimetable {
  const SharedTimetable({
    this.className = '',
    required this.periods,
    required this.subjects,
    required this.classes,
  });

  final String className;

  /// The rows of the grid.
  final List<Period> periods;

  /// The name is empty if the code was too full for it.
  final List<({String code, String name})> subjects;
  final List<SharedClass> classes;

  /// Up to Saturday or Sunday if there is a class.
  int get dayCount => classes.fold(
    DateTime.friday,
    (last, c) => c.weekday > last ? c.weekday : last,
  );

  SharedTimetable withoutNames() => SharedTimetable(
    className: className,
    periods: periods,
    subjects: [for (final s in subjects) (code: s.code, name: '')],
    classes: classes,
  );
}
