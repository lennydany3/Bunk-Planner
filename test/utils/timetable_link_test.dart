import 'package:bunk_planner/models/period.dart';
import 'package:bunk_planner/models/shared_timetable.dart';
import 'package:bunk_planner/utils/qr_rows.dart';
import 'package:bunk_planner/utils/timetable_link.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/design_week.dart';

const _site = 'https://bunk-planner.ascendry-apps.workers.dev';

SharedTimetable designShared({String className = 'III CSE-AIML A'}) {
  final setup = designWeek(DateTime(2026));
  return SharedTimetable(
    className: className,
    periods: designPeriods,
    subjects: [for (final s in setup.subjects) (code: s.code, name: s.name)],
    classes: [
      for (final s in setup.slots)
        (
          subject: s.subjectId - 1,
          weekday: s.weekday,
          time: Period(s.startMinute, s.endMinute),
        ),
    ],
  );
}

void expectSame(SharedTimetable? actual, SharedTimetable wanted) {
  expect(actual?.className, wanted.className);
  expect(actual?.periods, wanted.periods);
  expect(actual?.subjects, wanted.subjects);
  expect(actual?.classes, wanted.classes);
}

void main() {
  test('a timetable survives the link', () {
    final week = designShared();
    final link = Uri.parse(timetableLink(week, site: _site));
    expect(link.origin, _site);
    expectSame(decodeTimetable(link.fragment), week);
    expectSame(decodeTimetable('/${link.fragment.toLowerCase()}'), week);
  });

  test('other alphabets, odd times and Sundays', () {
    final week = SharedTimetable(
      className: 'அ பிரிவு',
      periods: const [],
      subjects: const [(code: 'த', name: 'தமிழ்'), (code: 'X', name: '')],
      classes: const [
        (subject: 1, weekday: 7, time: Period(1, 1440)),
        (subject: 0, weekday: 1, time: Period(485, 531)),
      ],
    );
    expectSame(decodeTimetable(encodeTimetable(week)), week);
    expect(week.dayCount, 7);
  });

  test('a broken link is no timetable, and never an error', () {
    final data = encodeTimetable(designShared());
    for (final text in ['', '/', 'A', 'hello world', '%%%', data + data]) {
      expect(decodeTimetable(text), null, reason: text);
    }
    for (var i = 0; i < data.length - 1; i++) {
      decodeTimetable(data.substring(0, i));
      final other = data[i] == 'A' ? 'B' : 'A';
      expect(
        decodeTimetable(data.replaceRange(i, i + 1, other)),
        null,
        reason: 'letter $i',
      );
    }
  });

  test('links that people already sent keep working', () {
    expectSame(
      decodeTimetable(
        'AECUGU2FEBAQDYADGIAQEQ2OCFBW63LQOV2GK4RAJZSXI53POJVXGAQAAAAJBWAEMRSA',
      ),
      const SharedTimetable(
        className: 'CSE A',
        periods: [Period(480, 530)],
        subjects: [(code: 'CN', name: 'Computer Networks')],
        classes: [
          (subject: 0, weekday: 1, time: Period(480, 530)),
          (subject: 0, weekday: 2, time: Period(600, 700)),
        ],
      ),
    );
  });

  group('QR code', () {
    test('fits with the names of a usual week', () {
      final rows = qrRowsFor(designShared(), site: _site);
      expect(rows.length, lessThanOrEqualTo(mostQrSquares));
      expect(
        rows.length,
        greaterThan(
          qrRowsFor(designShared().withoutNames(), site: _site).length,
        ),
      );
      expect(rows.every((r) => r.length == rows.length), true);
    });

    test('leaves the names out when they are too long', () {
      final week = designShared();
      final long = SharedTimetable(
        className: week.className,
        periods: week.periods,
        subjects: [
          for (final s in week.subjects) (code: s.code, name: s.name * 4),
        ],
        classes: week.classes,
      );
      expect(
        qrRowsFor(long, site: _site),
        qrRowsFor(week.withoutNames(), site: _site),
      );
    });
  });
}
