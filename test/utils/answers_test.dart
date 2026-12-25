import 'package:bunk_planner/utils/answers.dart';
import 'package:bunk_planner/utils/attendance_calculator.dart';
import 'package:bunk_planner/utils/dot_scene.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('day names', () {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    expect(joinDays(days, {3}), 'Thu');
    expect(joinDays(days, {4, 3}), 'Thu and Fri');
    expect(joinDays(days, {2, 3, 4}), 'Wed to Fri');
    expect(joinDays(days, {0, 2, 4}), 'Mon, Wed and Fri');
  });

  test('days off name every subject below the minimum, lowest first', () {
    DaysOffSubject subject(String name, int attended) => DaysOffSubject(
      name: name,
      classesMissed: 1,
      result: calculateAttendance(attended: attended, held: 20, minimum: 75),
    );
    String below(List<DaysOffSubject> subjects) =>
        daysOffBelow(DaysOffResult(DaysOffOutcome.belowMinimum, subjects), 75);
    final cc = subject('CC', 12), pe = subject('PE', 14);
    // Exactly on the minimum is safe.
    final dm = subject('DM', 15);
    expect(below([cc, pe, dm]), 'Below 75%: CC, PE');
    expect(below([cc, dm]), isEmpty); // The headline says it.
    expect(below([dm]), isEmpty);
  });

  test('the percentage now and after a skip', () {
    AttendanceResult of(int attended, int held) =>
        calculateAttendance(attended: attended, held: held, minimum: 75);
    expect(
      attendanceLine(of(39, 49), of(39, 50)),
      '79.6% now, 78.0% if you skip.',
    );
    expect(attendanceLine(of(39, 49), null), '79.6% now.');
    expect(attendanceLine(of(0, 0), of(0, 1)), isEmpty);
  });

  test('a class that cannot be skipped says attend', () {
    final result = calculateAttendance(attended: 15, held: 20, minimum: 75);
    expect(todayStatus(result, null), 'attend');
  });

  test('one skip left is singular, and the picture is from before', () {
    // Two skips before this one, so the road stays.
    final result = calculateAttendance(attended: 40, held: 52, minimum: 75);
    expect(result.skipsLeft, 1);
    final answer = todayAnswer('OS', result, skipped: true);
    expect(answer.line2, '1 skip left.');
    expect(answer.clip, DotClip.road);
  });
}
