import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/class_slot.dart';
import 'package:bunk_planner/models/period.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/utils/answers.dart';
import 'package:bunk_planner/utils/attendance_calculator.dart';
import 'package:bunk_planner/utils/class_schedule.dart';
import 'package:bunk_planner/utils/week_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/design_week.dart';

void main() {
  final monday = DateTime.utc(2026, 3, 23);
  final wednesday = DateTime.utc(2026, 3, 25);
  final now = DateTime(2026, 3, 25, 10, 3);

  AttendanceBook design() {
    final setup = designWeek(DateTime(2026, 3, 23));
    final book = AttendanceBook(subjects: setup.subjects, slots: setup.slots);
    return book..apply(catchUp(book, now: now));
  }

  group('most skips', () {
    int skips(int attended, int held, List<int> coming, {int minimum = 75}) =>
        mostSkips([
          (SubjectHours(attended: attended, held: held), coming),
        ], minimum: minimum);

    test('spends spare hours on the shortest classes first', () {
      // 20 of 24 leaves 2 spare hours.
      expect(skips(20, 24, [1, 1, 1]), 2);
      expect(skips(20, 24, [2, 1]), 1);
      expect(skips(20, 24, [2]), 1);
      expect(skips(19, 24, [2]), 0); // 1 spare hour.
      expect(skips(19, 24, [2, 1]), 1);
      expect(skips(20, 24, []), 0);
    });

    test('exactly on the minimum or below has nothing to spare', () {
      expect(skips(18, 24, [1]), 0);
      expect(skips(10, 24, [1]), 0);
      expect(skips(0, 0, [1]), 0);
    });

    test('adds up subjects, and one at risk takes nothing away', () {
      expect(
        mostSkips(const [
          (SubjectHours(attended: 20, held: 24), [1, 1, 1]),
          (SubjectHours(attended: 5, held: 24), [1]),
          (SubjectHours(attended: 19, held: 24), [1, 1]),
        ], minimum: 75),
        3,
      );
    });

    test('as many as really can be skipped, for every small case', () {
      for (var held = 1; held <= 30; held++) {
        for (var attended = 0; attended <= held; attended++) {
          for (final minimum in [50, 75, 80, 95]) {
            var real = 0;
            while (real < 4 && 100 * attended >= minimum * (held + real + 1)) {
              real++;
            }
            expect(
              skips(attended, held, [1, 1, 1, 1], minimum: minimum),
              real,
              reason: '$attended of $held at $minimum',
            );
          }
        }
      }
    });
  });

  test('headline and status words', () {
    expect(weekHeadline(9), 'skip up to 9.');
    expect(weekHeadline(0), 'go to all of it.');
    expect(weekHeadline(null), 'nothing left to attend.');
    expect(weekStatus(WeekStatus.over, null), 'over');
    expect(weekStatus(WeekStatus.skipped, null), 'skipped');
    expect(weekStatus(WeekStatus.cancelled, null), 'cancelled');
    expect(weekStatus(WeekStatus.onDuty, null), 'on duty');
  });

  group('blocks', () {
    test('past, running and coming classes', () {
      final week = weekBlocks(design(), now: now);
      expect(week, hasLength(28));
      final coming = week.where((b) => b.status == WeekStatus.coming);
      expect(coming, hasLength(16));
      expect(coming.first.subject.code, 'CN'); // Still running.
      expect(coming.first.startMinute, 580);
    });

    test('skipped, cancelled and holidays', () {
      final book = design();
      final id = slotRecordId(monday, 1);
      book.apply(
        BookChange(
          records: [book.records[id]!.withStatus(ClassStatus.skipped)],
          marks: {addDaysUtc(monday, 3): DayMark.holiday},
        ),
      );
      final week = weekBlocks(book, now: now);
      expect(week.first.status, WeekStatus.skipped);
      expect(week.where((b) => b.date.weekday == 4), isEmpty);
    });

    test('nothing after the semester ends', () {
      final week = weekBlocks(design(), now: now, semesterEnds: wednesday);
      expect(week.map((b) => b.date.weekday).toSet(), {1, 2, 3});
    });

    test('a class that moved shows where it was, and only once', () {
      final book = design();
      book.apply(
        BookChange(
          removedSlots: [1],
          slots: [
            ClassSlot(
              id: 99,
              subjectId: 1,
              weekday: 1,
              startMinute: 490,
              endMinute: 525,
              addedAt: now,
            ),
          ],
        ),
      );
      final first = weekBlocks(
        book,
        now: now,
      ).where((b) => b.date == monday && b.startMinute < 530).toList();
      expect(first.single.startMinute, 480);
      expect(first.single.recordId, slotRecordId(monday, 1));
      // Next Monday it is at the new time.
      final next = weekBlocks(book, now: DateTime(2026, 3, 30, 7));
      expect(next.first.startMinute, 490);
    });

    test('Sunday still belongs to the week before it', () {
      final week = weekBlocks(design(), now: DateTime(2026, 3, 29, 12));
      expect(week.first.date, monday);
      expect(week.any((b) => b.status == WeekStatus.coming), false);
    });
  });

  group('scale', () {
    final week = weekBlocks(design(), now: now);
    WeekScale fit(double height, {List<WeekBlock>? blocks}) => WeekScale.fit(
      blocks: blocks ?? week,
      periods: designPeriods,
      height: height,
      smallest: 44,
    );

    test('fits, but keeps the shortest class tall enough', () {
      expect(fit(1000).perMinute, 1.02);
      expect(fit(400).height, closeTo(400, 0.001));
      expect(fit(200).perMinute * 45, closeTo(44, 0.001));
      expect(fit(200).height, greaterThan(200)); // Scrolls.
    });

    test('a long day never gets taller than 440', () {
      final long = [
        for (final (id, start) in [(1, 480), (2, 1000)])
          WeekBlock(
            recordId: '$id',
            date: monday,
            subject: const Subject(id: 1, name: 'A'),
            startMinute: start,
            endMinute: start + 120,
            hours: 2,
            status: WeekStatus.over,
          ),
      ];
      expect(fit(1000, blocks: long).height, closeTo(440, 0.001));
    });

    test('start times leave room for the time it is now', () {
      List<int> times(int? now) => startTimes(
        fit(1000),
        blocks: week,
        periods: designPeriods,
        apart: 16,
        now: now,
      );
      expect(times(null), [480, 530, 580, 650, 700, 795, 840]);
      expect(times(603), contains(580));
      expect(times(590), isNot(contains(580)));
    });

    test('end times go below the start, where there is room', () {
      List<int?> ends(List<int> starts, double line) => endTimes(
        fit(1000),
        starts: starts,
        blocks: week,
        periods: designPeriods,
        line: line,
      );
      expect(ends([480, 530, 580, 650, 700, 795, 840], 16), [
        530, 580, 630, 700, 750, 840, 885, //
      ]);
      expect(ends([480, 485], 16), [null, null]); // No room, no such period.
      expect(ends([480, 530], 100), [null, 580]);
    });

    test('breaks have names, unless a class runs through', () {
      List<String> names(List<Period> periods) => [
        for (final g in namedGaps(
          fit(1000),
          periods: periods,
          firstDay: week.where((b) => b.date == monday),
        ))
          '${g.name} ${g.from}',
      ];
      expect(names(designPeriods), ['Break 630', 'Lunch 750']);
      expect(names(const [Period(480, 530), Period(540, 590)]), isEmpty);
      expect(names(const [Period(480, 530), Period(580, 630)]), isEmpty);
    });

    test('a week without classes still has a scale', () {
      expect(fit(400, blocks: []).height, greaterThan(0));
    });
  });
}

DateTime addDaysUtc(DateTime day, int days) => day.add(Duration(days: days));
