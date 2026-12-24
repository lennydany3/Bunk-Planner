import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/utils/attendance_calculator.dart';
import 'package:bunk_planner/utils/class_schedule.dart';
import 'package:bunk_planner/utils/notification_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/design_week.dart';

void main() {
  // A Wednesday, while its third class runs. Two hours of classes are over.
  final now = DateTime(2026, 3, 25, 10, 3);
  AttendanceBook design() {
    final setup = designWeek(DateTime(2026, 3, 23));
    final book = AttendanceBook(subjects: setup.subjects, slots: setup.slots);
    return book..apply(catchUp(book, now: now));
  }

  List<int> perDay(List<Question> questions) => [
    for (var i = 0; i <= 7; i++)
      questions
          .where((q) => dateOfMoment(q.moment) == DateTime(2026, 3, 25 + i))
          .length,
  ];

  test('every class that ends in the next 7 days, at its end', () {
    final questions = questionsToAsk(design(), now: now);
    // Wed 4 left, Thu, Fri, weekend, Mon, Tue, and Wed up to 10:03.
    expect(perDay(questions), [4, 6, 6, 0, 0, 5, 5, 2]);
    expect(questions.first.moment, DateTime(2026, 3, 25, 10, 30));
    expect(questions.first.code, 'CN');
    expect(questions.map((q) => q.id).toSet(), hasLength(28));
    // A two hour lab asks once, after its last hour.
    expect(
      questions.where(
        (q) => q.code == 'ML' && q.moment == DateTime(2026, 3, 26, 14, 45),
      ),
      hasLength(1),
    );
  });

  test('a holiday, a day off, a cancelled class and the last day', () {
    final book = design();
    final thursday = DateTime.utc(2026, 3, 26);
    final cancelled = slotsOn(book, DateTime.utc(2026, 3, 25))[3];
    book.apply(
      BookChange(
        marks: {
          thursday: DayMark.holiday,
          DateTime.utc(2026, 3, 27): DayMark.dayOff,
        },
        records: [
          recordFor(
            cancelled,
            DateTime.utc(2026, 3, 25),
            ClassStatus.cancelled,
          ),
        ],
      ),
    );
    final questions = questionsToAsk(
      book,
      now: now,
      semesterEnds: DateTime.utc(2026, 3, 30),
    );
    expect(perDay(questions), [3, 0, 0, 0, 0, 5, 0, 0]);
    expect(questions.map((q) => q.code).take(3), ['CN', 'ML', 'OE']);
  });

  test('no question for a class on duty', () {
    final book = design();
    final date = DateTime.utc(2026, 3, 25);
    final id = slotRecordId(date, slotsOn(book, date)[3].id);
    expect(questionsToAsk(book, now: now).map((q) => q.recordId), contains(id));
    book.apply(markClass(book, id, ClassStatus.onDuty)!);
    final after = questionsToAsk(book, now: now).map((q) => q.recordId);
    expect(after, isNot(contains(id)));
    final later = DateTime(2026, 3, 25, 18);
    expect(isStillAsked(book, id, now: later), false);
  });

  test('ids fit into 32 bits and do not meet', () {
    expect(questionId(DateTime.utc(2199, 12, 31), 999999), lessThan(1 << 31));
    expect(
      lowWarningId(100000),
      allOf(lessThan(1 << 31), greaterThan(1999999999)),
    );
  });

  test('which questions may still appear or stay', () {
    final book = design();
    final wednesday = DateTime.utc(2026, 3, 25);
    bool asked(String id) => isStillAsked(book, id, now: now);
    final [first, _, third, ...] = slotsOn(book, wednesday);
    final id = slotRecordId(wednesday, first.id);
    // It counts as attended by itself, but nobody answered. Android may still
    // be about to show it.
    expect(book.records[id]!.status, ClassStatus.attended);
    expect(asked(id), true);
    expect(asked(slotRecordId(wednesday, third.id)), false); // Not over.
    expect(asked('2026-03-25/999'), false);
    expect(asked('nonsense'), false);
    book.apply(markClass(book, id, ClassStatus.skipped)!);
    expect(asked(id), false);
  });

  group('low attendance', () {
    AttendanceResult result(int attended, int held) =>
        calculateAttendance(attended: attended, held: held, minimum: 75);

    test('says how many are left', () {
      expect(lowWarning('CN', result(20, 24), result(20, 25)), (
        title: 'One skip left in CN',
        text: 'After that, every class counts.',
      ));
      expect(lowWarning('CN', result(21, 27), result(21, 28)), (
        title: 'Go to CN',
        text: "No skips left. Don't miss the next one.",
      ));
      // A two hour lab can go from one left to below the minimum.
      expect(lowWarning('CN', result(19, 25), result(19, 26)), null);
      expect(lowWarning('CN', result(20, 25), result(20, 27)), (
        title: 'Go to CN',
        text: 'No skips left. Attend the next 1.',
      ));
    });

    test('only for a drop to 1 or 0', () {
      expect(lowWarning('CN', result(30, 30), result(30, 31)), null);
      expect(lowWarning('CN', result(20, 25), result(20, 25)), null);
      expect(lowWarning('CN', result(10, 25), result(10, 26)), null);
    });
  });
}

DateTime dateOfMoment(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);
