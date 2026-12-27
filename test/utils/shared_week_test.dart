import 'package:bunk_planner/models/period.dart';
import 'package:bunk_planner/models/shared_timetable.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/utils/shared_week.dart';
import 'package:flutter_test/flutter_test.dart';

import 'timetable_link_test.dart' show designShared;

void main() {
  test('a shared week has every class, and no questions', () {
    final shared = designShared();
    final week = weekOfShared(shared);
    expect(week.className, shared.className);
    expect(week.draft.periods, shared.periods);
    expect(week.draft.classes, hasLength(shared.classes.length));
    expect(week.draft.atOtherTimes, isEmpty);
    expect(week.questionsFor((_) => ''), isEmpty);
    // A lab over two periods counts as two hours.
    for (final p in week.draft.placed) {
      expect(p.item.hours, p.last - p.first + 1);
    }
    expect(week.draft.classes.any((c) => c.hours == 2), true);
  });

  group('subjects', () {
    const time = Period(480, 530);
    List<int> ids(
      List<({String code, String name})> subjects,
      List<Subject> existing,
    ) => [
      for (final c in weekOfShared(
        SharedTimetable(
          periods: const [time],
          subjects: subjects,
          classes: [
            for (final (i, _) in subjects.indexed)
              (subject: i, weekday: i + 1, time: time),
          ],
        ),
        existing: existing,
      ).draft.classes)
        c.subjectId,
    ];
    const mine = [
      Subject(id: 1, name: 'Computer Networks', code: 'CN'),
      Subject(id: 2, name: 'Deep Learning', code: 'PE'),
    ];

    test('that are in the app keep their attendance', () {
      expect(ids([(code: 'NET', name: 'computer networks')], mine), [1]);
    });

    test("a friend's elective with the same code is another one", () {
      expect(ids([(code: 'PE', name: 'Information Retrieval')], mine), [-1]);
    });

    test('without a name the code counts', () {
      expect(ids([(code: 'PE', name: ''), (code: 'OE', name: '')], mine), [
        2,
        -1,
      ]);
    });
  });

  test('odd times and Sundays are kept, by their length', () {
    final week = weekOfShared(
      const SharedTimetable(
        periods: [Period(480, 530), Period(530, 580)],
        subjects: [(code: 'X', name: '')],
        classes: [
          (subject: 0, weekday: 7, time: Period(480, 530)),
          (subject: 0, weekday: 1, time: Period(600, 700)),
        ],
      ),
    );
    expect(week.draft.classes.map((c) => c.hours), [1, 2]);
    expect(week.draft.atOtherTimes, hasLength(2));
  });
}
