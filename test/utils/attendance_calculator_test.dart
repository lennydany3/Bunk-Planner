import 'package:bunk_planner/utils/attendance_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('one subject, spec section 7', () {
    // attended, held, hours per class, minimum, percent, safe, skips, needed
    const rows = [
      (39, 49, 1, 75, '79.6%', true, 3, null),
      (31, 40, 1, 75, '77.5%', true, 1, null),
      (35, 48, 1, 75, '72.9%', false, 0, 4),
      (30, 36, 2, 75, '83.3%', true, 2, null),
      (44, 50, 1, 75, '88.0%', true, 8, null),
      (39, 52, 1, 75, '75.0%', true, 0, 3),
      (31, 41, 1, 75, '75.6%', true, 0, 2),
      (39, 49, 1, 80, '79.6%', false, 0, 1),
      (31, 40, 1, 80, '77.5%', false, 0, 5),
      (30, 36, 2, 80, '83.3%', true, 0, 1),
      (39, 49, 1, 65, '79.6%', true, 11, null),
      (0, 1, 1, 75, '0.0%', false, 0, 3),
      (1, 1, 1, 75, '100.0%', true, 0, 2),
    ];
    for (final (a, t, u, p, percent, safe, skips, needed) in rows) {
      test('$a of $t, $u h classes, minimum $p', () {
        final result = calculateAttendance(
          attended: a,
          held: t,
          minimum: p,
          hoursPerClass: u,
        );
        expect(result.percentLabel, percent);
        expect(result.isSafe, safe);
        expect(result.skipsLeft, skips);
        expect(result.classesNeeded, needed);
      });
    }
  });

  group('after a skip', () {
    // attended, held, hours of the class, percent, safe
    const rows = [
      (39, 49, 1, '78.0%', true),
      (31, 40, 1, '75.6%', true),
      (30, 39, 1, '75.0%', true), // Exactly on the minimum.
      (35, 48, 1, '71.4%', false),
      (30, 36, 2, '78.9%', true), // A lab costs both of its hours.
      (0, 0, 1, '0.0%', false),
    ];
    for (final (a, t, hours, percent, safe) in rows) {
      test('$a of $t, $hours h', () {
        final after = calculateAfterSkip(
          calculateAttendance(attended: a, held: t, minimum: 75),
          hours: hours,
          minimum: 75,
        );
        expect((after.attended, after.held), (a, t + hours));
        expect(after.percentLabel, percent);
        expect(after.isSafe, safe);
      });
    }
  });

  test('no classes yet shows no percentage and no skips', () {
    final result = calculateAttendance(attended: 0, held: 0, minimum: 75);
    expect(result.percentLabel, '-');
    expect(result.skipsLeft, 0);
    expect(result.classesNeeded, 3);
  });

  test('a percentage below the minimum never rounds up to it', () {
    final result = calculateAttendance(attended: 76, held: 117, minimum: 65);
    expect(result.isSafe, false);
    expect(result.percentLabel, '64.9%');
  });

  test('skips and classes needed are exact for every small total', () {
    bool safe(int a, int t, int p) => 100 * a >= p * t;
    for (var p = 50; p <= 95; p += 5) {
      for (var u = 1; u <= 3; u++) {
        for (var t = 0; t <= 60; t++) {
          for (var a = 0; a <= t; a++) {
            final r = calculateAttendance(
              attended: a,
              held: t,
              minimum: p,
              hoursPerClass: u,
            );
            final reason = '$a/$t u$u p$p';
            expect(r.isSafe, safe(a, t, p), reason: reason);
            if (r.isSafe) {
              expect(safe(a, t + r.skipsLeft * u, p), true, reason: reason);
              expect(
                safe(a, t + (r.skipsLeft + 1) * u, p),
                false,
                reason: reason,
              );
            }
            final n = r.classesNeeded;
            expect(n == null, r.skipsLeft > 0, reason: reason);
            if (n == null) continue;
            // Safe: enough to skip once after. Below: enough to be safe.
            final skip = r.isSafe ? u : 0;
            expect(n, greaterThan(0), reason: reason);
            expect(safe(a + n * u, t + n * u + skip, p), true, reason: reason);
            final m = n - 1;
            expect(safe(a + m * u, t + m * u + skip, p), false, reason: reason);
          }
        }
      }
    }
  });

  group('days off, spec section 7', () {
    const subjects = {
      'DBMS': SubjectHours(attended: 39, held: 49),
      'Maths': SubjectHours(attended: 31, held: 40),
      'OS': SubjectHours(attended: 35, held: 48),
      'ML Lab': SubjectHours(attended: 30, held: 36, hoursPerClass: 2),
      'Networks': SubjectHours(attended: 44, held: 50),
    };
    const today = {
      'DBMS': [1],
      'Maths': [1],
      'OS': [1],
      'ML Lab': [2],
    };
    const days = [
      {
        'DBMS': [1],
        'Maths': [1],
        'OS': [1],
        'Networks': [1],
      },
      {
        'DBMS': [1],
        'Maths': [1],
        'Networks': [1],
      },
      {
        'DBMS': [1],
        'Maths': [1, 1],
        'ML Lab': [2],
      },
    ];
    const wed = 0, thu = 1, fri = 2;

    DaysOffResult plan(Set<int> picked) => calculateDaysOff(
      subjects: subjects,
      restOfToday: today,
      days: days,
      picked: picked,
      minimum: 75,
    );
    Set<int>? smaller(Set<int> picked) => bestSmallerDaysOff(
      subjects: subjects,
      restOfToday: today,
      days: days,
      picked: picked,
      minimum: 75,
    );

    const below = DaysOffOutcome.belowMinimum;
    const rows = [
      ({thu}, DaysOffOutcome.safe, 'Maths', 33, 43, '76.7%', 1),
      ({fri}, DaysOffOutcome.onlyJustSafe, 'Maths', 34, 45, '75.6%', 0),
      ({thu, fri}, below, 'Maths', 33, 45, '73.3%', 0),
      ({wed}, below, 'OS', 36, 50, '72.0%', 0),
      ({wed, thu, fri}, below, 'Maths', 32, 45, '71.1%', 0),
    ];
    for (final (picked, outcome, name, a, t, percent, skips) in rows) {
      test('days $picked', () {
        final result = plan(picked);
        final lowest = result.lowest!;
        expect(result.outcome, outcome);
        expect(lowest.name, name);
        expect(lowest.result.attended, a);
        expect(lowest.result.held, t);
        expect(lowest.result.percentLabel, percent);
        expect(lowest.result.skipsLeft, skips);
      });
    }

    test('the button offers the best smaller choice', () {
      expect(smaller({thu, fri}), {thu});
      expect(smaller({wed}), null);
      expect(smaller({wed, thu, fri}), {thu});
    });

    test('nothing picked', () {
      expect(plan({}).outcome, DaysOffOutcome.nothingPicked);
      expect(plan({}).lowest, null);
    });

    test('the cost lists classes, lowest attendance first', () {
      String cost(Set<int> picked) =>
          plan(picked).subjects
              .map((s) => '${s.classesMissed} ${s.name}')
              .join(', ');
      expect(cost({thu}), '1 Maths, 1 DBMS, 1 Networks');
      expect(cost({thu, fri}), '3 Maths, 2 DBMS, 1 ML Lab, 1 Networks');
    });
  });

  test('one zero-skip subject makes a plan only just safe', () {
    // The lower subject has a skip left; the higher one, a long lab, has none.
    final result = calculateDaysOff(
      subjects: const {
        'Low': SubjectHours(attended: 77, held: 99),
        'Lab': SubjectHours(attended: 8, held: 8, hoursPerClass: 2),
      },
      restOfToday: const {},
      days: const [
        {
          'Low': [1],
          'Lab': [2],
        },
      ],
      picked: const {0},
      minimum: 75,
    );
    expect(result.lowest!.name, 'Low');
    expect(result.lowest!.result.skipsLeft, greaterThan(0));
    expect(result.outcome, DaysOffOutcome.onlyJustSafe);
  });

  test('a lab costs its own hours, phase 6 spec section 1', () {
    int skips(int attended, int hours) => calculateAttendance(
      attended: attended,
      held: 24,
      minimum: 75,
      hoursPerClass: hours,
    ).skipsLeft;
    expect(skips(20, 1), 2);
    expect(skips(20, 2), 1);
    expect(skips(19, 1), 1);
    expect(skips(19, 2), 0);
  });

  test('days off count real classes of different lengths', () {
    final result = calculateDaysOff(
      subjects: const {'CN': SubjectHours(attended: 40, held: 44)},
      restOfToday: const {},
      days: const [
        {
          'CN': [1, 2],
        },
      ],
      picked: const {0},
      minimum: 75,
    );
    expect(result.lowest!.classesMissed, 2);
    expect(result.lowest!.result.held, 47);
    expect(result.lowest!.result.attended, 40);
  });
}
