import 'package:bunk_planner/models/period.dart';
import 'package:bunk_planner/models/week_class.dart';
import 'package:bunk_planner/utils/day_periods.dart';
import 'package:bunk_planner/utils/subject_code.dart';
import 'package:bunk_planner/utils/week_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/design_week.dart';

void main() {
  test('codes', () {
    expect(makeCode('DBMS'), 'DBMS');
    expect(makeCode('Maths'), 'Maths');
    expect(makeCode('Networks'), 'Netw');
    expect(makeCode('Computer Networks'), 'CN');
    expect(makeCode(' formal language  and automata '), 'FLA');
    expect(makeCode('ML Lab'), 'ML');
    expect(makeCode('a b c d e f g'), 'BCDEF');
    expect(makeCode(''), '');
    expect(uniqueCode('CN', ['DM']), 'CN');
    expect(uniqueCode('CN', ['cn', 'CN2']), 'CN3');
    expect(uniqueCode('Maths', ['Maths']), 'Math2');
    expect(uniqueCode('', []), 'SUB');
  });

  group('class times', () {
    const usual = DayTimes();

    test('the usual day', () {
      final p = usual.periods;
      expect(p, hasLength(7));
      expect(p[0], const Period(480, 530));
      expect(p[3], const Period(650, 700)); // After the 20 minute break.
      expect(p[5], const Period(795, 845)); // After lunch.
      expect(DayPlan(p).hasSingleChanges, false);
    });

    test('the design day is the usual one with shorter afternoons', () {
      final plan = DayPlan(designPeriods);
      expect(plan.times.length, 50);
      expect((plan.times.breakAfter, plan.times.breakMinutes), (3, 20));
      expect((plan.times.lunchAfter, plan.times.lunchMinutes), (5, 45));
      expect(plan.hasSingleChanges, true);
    });

    test('limits', () {
      DayTimes many(DayTimes t, DayTimes Function(DayTimes) f) {
        for (var i = 0; i < 300; i++) {
          t = f(t);
        }
        return t;
      }

      expect(many(usual, (t) => t.moveFirst(-5)).first, 360);
      expect(many(usual, (t) => t.changeLength(-5)).length, 20);
      expect(many(usual, (t) => t.changeCount(1)).count, 12);
      expect(many(usual, (t) => t.changeBreak(-5)).breakMinutes, 0);
      final late = many(usual, (t) => t.moveFirst(5).changeLength(5));
      expect(late.periods.last.endMinute, lessThanOrEqualTo(24 * 60));
    });

    test('one class changes alone and never overlaps', () {
      final plan = DayPlan.from(usual);
      expect(plan.moveStart(1, -5), same(plan)); // Class 1 is there.
      expect(plan.moveEnd(1, 5), same(plan));
      final next = plan.moveEnd(2, 20); // Fills the break.
      expect(next.periods[2], const Period(580, 650));
      expect(next.periods[3], plan.periods[3]);
      expect(next.moveEnd(2, 5), same(next));
      expect(next.hasSingleChanges, true);
    });

    test('periods from classes that were typed in one by one', () {
      final periods = periodsFromClasses([
        (startMinute: 600, endMinute: 660, hours: 1),
        (startMinute: 600, endMinute: 660, hours: 1),
        (startMinute: 840, endMinute: 960, hours: 2),
        (startMinute: 630, endMinute: 690, hours: 1), // Overlaps the first.
      ]);
      expect(periods, const [
        Period(600, 660),
        Period(840, 900),
        Period(900, 960),
      ]);
    });
  });

  group('week', () {
    final empty = WeekDraft(periods: designPeriods);

    test('tap fills, clears and replaces', () {
      var week = empty.tap(1, 0, 7);
      expect(week.classes.single.startMinute, 480);
      expect(week.tap(1, 0, 7).classes, isEmpty);
      week = week.tap(1, 0, 8);
      expect(week.classes.single.subjectId, 8);
      // One after the other stay two classes.
      expect(week.tap(1, 1, 8).classes, hasLength(2));
    });

    test('joining stops at breaks and swallows what is below', () {
      final week = empty.tap(1, 4, 9).join(1, 3, 6, 7);
      final lab = week.classes.single;
      expect((lab.startMinute, lab.endMinute, lab.hours), (650, 750, 2));
      expect(lab.subjectId, 7);
      expect(week.at(1, 4)!.first, 3);
      // Growing keeps the subject that is there.
      final grown = empty.tap(1, 0, 9).join(1, 0, 2, 7).classes.single;
      expect((grown.subjectId, grown.hours), (9, 3));
      expect(week.join(1, 3, 3, 7), same(week));
      // Another subject takes the whole lab.
      expect(week.tap(1, 4, 5).classes.single.hours, 2);
    });

    test('classes on the grid move with it, others stay', () {
      const odd = WeekClass(
        subjectId: 1,
        weekday: 2,
        startMinute: 500,
        endMinute: 560,
        hours: 1,
      );
      final week = empty.tap(1, 0, 7).join(1, 3, 4, 7).replace(null, odd);
      expect(week.atOtherTimes, [odd]);
      expect(week.inTheWay(2, 0), odd);
      expect(week.tap(2, 0, 7), same(week));
      final later = week.withPeriods(const DayTimes(first: 540).periods);
      expect(later.classes[0].startMinute, 540);
      expect(later.classes[1].startMinute, 710);
      expect(later.classes[1].endMinute, 810);
      expect(later.classes[1].hours, 2);
      expect(later.classes[2], odd);
      // Rows that are gone lose no class.
      final short = week.withPeriods(designPeriods.sublist(0, 3));
      expect(short.classes, hasLength(3));
      expect(short.atOtherTimes, hasLength(2));
    });

    test('length in periods', () {
      final one = empty.tap(1, 3, 7).classes.single;
      final two = empty.withHours(one, 2)!;
      expect((two.endMinute, two.hours), (750, 2));
      expect(empty.withHours(one, 3), null); // Lunch.
      expect(empty.withHours(one, 0), null);
      final odd = one.copyWith(startMinute: 655, endMinute: 705);
      expect(empty.withHours(odd, 2)!.endMinute, 755);
      expect(empty.tap(1, 4, 9).clashOf(two)!.subjectId, 9);
    });

    test('a draft survives as text', () {
      final week = empty.tap(1, 0, -1).withSaturday();
      final back = WeekDraft.fromJson(week.toJson())!;
      expect(back.classes, week.classes);
      expect(back.periods, week.periods);
      expect(back.showSaturday, true);
      expect(WeekDraft.fromJson('{"v":1}'), null);
      expect(WeekDraft.fromJson('nonsense'), null);
      expect(week.onlySubjects({1, 2}).classes, isEmpty);
    });
  });
}
