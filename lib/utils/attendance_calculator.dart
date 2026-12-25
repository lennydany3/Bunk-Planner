/// All attendance maths. Whole numbers only, so landing exactly on the minimum
/// always counts as safe.
library;

/// The answer for one subject.
class AttendanceResult {
  const AttendanceResult({
    required this.attended,
    required this.held,
    required this.isSafe,
    required this.skipsLeft,
    required this.classesNeeded,
    required this.percentLabel,
  });

  final int attended;
  final int held;

  /// At or above the minimum.
  final bool isSafe;

  /// Classes that can be missed right now without going below the minimum.
  final int skipsLeft;

  /// Classes to attend in a row. When safe, to earn one skip. When below, to
  /// get back to the minimum. Null while there are skips left.
  final int? classesNeeded;

  /// For example `79.6%`, or `-` before the first class.
  final String percentLabel;
}

/// Hours so far for one subject. [hoursPerClass] is the length of its shortest
/// class.
class SubjectHours {
  const SubjectHours({
    required this.attended,
    required this.held,
    this.hoursPerClass = 1,
  });

  final int attended;
  final int held;
  final int hoursPerClass;
}

/// How picked days off turn out.
enum DaysOffOutcome { nothingPicked, safe, onlyJustSafe, belowMinimum }

/// One subject that loses classes to the picked days.
class DaysOffSubject {
  const DaysOffSubject({
    required this.name,
    required this.classesMissed,
    required this.result,
  });

  final String name;
  final int classesMissed;
  final AttendanceResult result;
}

class DaysOffResult {
  const DaysOffResult(this.outcome, this.subjects);

  final DaysOffOutcome outcome;

  /// Subjects that lose a class, lowest attendance first.
  final List<DaysOffSubject> subjects;

  DaysOffSubject? get lowest => subjects.isEmpty ? null : subjects.first;
}

/// Works out one subject. [minimum] is a percentage below 100.
AttendanceResult calculateAttendance({
  required int attended,
  required int held,
  required int minimum,
  int hoursPerClass = 1,
}) {
  assert(attended >= 0 && attended <= held);
  assert(minimum > 0 && minimum < 100);
  assert(hoursPerClass > 0);

  final gap = minimum * held - 100 * attended;
  final isSafe = gap <= 0;
  final skips = isSafe ? (-gap ~/ minimum) ~/ hoursPerClass : 0;
  final gainPerClass = (100 - minimum) * hoursPerClass;

  int? needed;
  if (!isSafe) {
    needed = _divideUp(gap, gainPerClass);
  } else if (skips == 0) {
    needed = _divideUp(gap + minimum * hoursPerClass, gainPerClass);
  }

  return AttendanceResult(
    attended: attended,
    held: held,
    isSafe: isSafe,
    skipsLeft: skips,
    classesNeeded: needed,
    percentLabel: _percentLabel(attended, held, minimum, isSafe),
  );
}

/// What is left of [before] once a class of [hours] is skipped.
AttendanceResult calculateAfterSkip(
  AttendanceResult before, {
  required int hours,
  required int minimum,
}) => calculateAttendance(
  attended: before.attended,
  held: before.held + hours,
  minimum: minimum,
  hoursPerClass: hours,
);

/// Works out what happens if the days in [picked] are taken off.
///
/// Both lists hold the hours of each class, by subject. [restOfToday] is what
/// is still to come today, which counts as attended. [days] are the coming
/// days, in order. [picked]
/// holds indexes into [days]. Days up to the last picked one count as attended
/// unless picked. Only subjects that lose a class decide the outcome.
DaysOffResult calculateDaysOff({
  required Map<String, SubjectHours> subjects,
  required Map<String, List<int>> restOfToday,
  required List<Map<String, List<int>>> days,
  required Set<int> picked,
  required int minimum,
}) {
  if (picked.isEmpty) {
    return const DaysOffResult(DaysOffOutcome.nothingPicked, []);
  }
  final lastPicked = picked.reduce((a, b) => a > b ? a : b);

  final affected = <DaysOffSubject>[];
  for (final MapEntry(key: name, value: hours) in subjects.entries) {
    final today = _sum(restOfToday[name]);
    var attended = hours.attended + today;
    var held = hours.held + today;
    var missedClasses = 0;
    for (var day = 0; day <= lastPicked; day++) {
      final dayHours = _sum(days[day][name]);
      held += dayHours;
      if (picked.contains(day)) {
        missedClasses += days[day][name]?.length ?? 0;
      } else {
        attended += dayHours;
      }
    }
    if (missedClasses == 0) continue;
    affected.add(
      DaysOffSubject(
        name: name,
        classesMissed: missedClasses,
        result: calculateAttendance(
          attended: attended,
          held: held,
          minimum: minimum,
          hoursPerClass: hours.hoursPerClass,
        ),
      ),
    );
  }

  final order = subjects.keys.toList();
  affected.sort((x, y) {
    final a = x.result, b = y.result;
    final byShare = (a.attended * b.held).compareTo(b.attended * a.held);
    if (byShare != 0) return byShare;
    return order.indexOf(x.name).compareTo(order.indexOf(y.name));
  });

  final DaysOffOutcome outcome;
  if (affected.any((s) => !s.result.isSafe)) {
    outcome = DaysOffOutcome.belowMinimum;
  } else if (affected.any((s) => s.result.skipsLeft == 0)) {
    outcome = DaysOffOutcome.onlyJustSafe;
  } else {
    outcome = DaysOffOutcome.safe;
  }
  return DaysOffResult(outcome, affected);
}

/// The first smaller set of picked days that stays safe: largest sets first,
/// then earliest days first. Null if there is none.
Set<int>? bestSmallerDaysOff({
  required Map<String, SubjectHours> subjects,
  required Map<String, List<int>> restOfToday,
  required List<Map<String, List<int>>> days,
  required Set<int> picked,
  required int minimum,
}) {
  final sorted = picked.toList()..sort();
  for (var size = sorted.length - 1; size > 0; size--) {
    for (final choice in _combinations(sorted, size)) {
      final result = calculateDaysOff(
        subjects: subjects,
        restOfToday: restOfToday,
        days: days,
        picked: choice.toSet(),
        minimum: minimum,
      );
      if (result.outcome != DaysOffOutcome.belowMinimum) return choice.toSet();
    }
  }
  return null;
}

/// Every choice of [size] items, earliest items first.
Iterable<List<int>> _combinations(List<int> items, int size) sync* {
  if (size == 0) {
    yield const [];
    return;
  }
  for (var i = 0; i <= items.length - size; i++) {
    for (final rest in _combinations(items.sublist(i + 1), size - 1)) {
      yield [items[i], ...rest];
    }
  }
}

int _sum(List<int>? hours) => (hours ?? const []).fold(0, (a, b) => a + b);

/// Division that rounds up. Both numbers are positive here.
int _divideUp(int value, int by) => (value + by - 1) ~/ by;

String _percentLabel(int attended, int held, int minimum, bool isSafe) {
  if (held == 0) return '-';
  var tenths = (2000 * attended + held) ~/ (2 * held);
  // Never show the minimum itself while below it: 76 of 117 is 64.96%.
  if (!isSafe && tenths >= minimum * 10) tenths = minimum * 10 - 1;
  return '${tenths ~/ 10}.${tenths % 10}%';
}
