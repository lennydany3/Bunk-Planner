import 'package:bunk_planner/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('months keep the day, or take their last one', () {
    expect(addMonths(DateTime.utc(2026, 4, 30), 1), DateTime.utc(2026, 5, 30));
    expect(addMonths(DateTime.utc(2026, 1, 31), 1), DateTime.utc(2026, 2, 28));
    expect(addMonths(DateTime.utc(2028, 1, 31), 1), DateTime.utc(2028, 2, 29));
    expect(addMonths(DateTime.utc(2026, 12, 15), 1), DateTime.utc(2027, 1, 15));
    expect(
      addMonths(DateTime.utc(2027, 1, 31), -2),
      DateTime.utc(2026, 11, 30),
    );
  });

  test('clock times and names', () {
    expect(clockTime(0), '12:00');
    expect(clockTime(9 * 60 + 5), '9:05');
    expect(clockTime(12 * 60), '12:00');
    expect(clockTime(13 * 60), '1:00');
    expect(dayAndMonth(DateTime.utc(2026, 4, 30)), '30 Apr');
    expect(monthAndYear(DateTime.utc(2026, 9, 30)), 'September 2026');
    expect(nameOfWeekday(DateTime.sunday), 'Sunday');
  });
}
