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

  test('one skip left is singular, and the picture is from before', () {
    // Two skips before this one, so the road stays.
    final result = calculateAttendance(attended: 40, held: 52, minimum: 75);
    expect(result.skipsLeft, 1);
    final answer = todayAnswer('OS', result, skipped: true);
    expect(answer.line2, '1 skip left.');
    expect(answer.clip, DotClip.road);
  });
}
