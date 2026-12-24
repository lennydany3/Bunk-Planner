import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/customer.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/models/timetable_copy.dart';
import 'package:bunk_planner/utils/backup_format.dart';
import 'package:bunk_planner/utils/customer_facts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_admin.dart';

Customer person(String uid, int attended, int held, {DateTime? at}) => Customer(
  uid: uid,
  savedAt: at,
  copy: TimetableCopy(
    book: AttendanceBook(
      subjects: [
        Subject(id: 1, name: 'OS', startAttended: attended, startHeld: held),
      ],
    ),
    settings: AppSettings(personName: uid),
  ),
);

void main() {
  test('a customer gets the same answers as in the app', () {
    expect(customerStatus(person('a', 39, 49)), '79.6%');
    expect(customerStatus(person('a', 35, 48)), '72.9%, low');
    expect(customerStatus(person('a', 39, 52)), '75.0%'); // On the minimum.
    expect(customerStatus(person('a', 0, 0)), '-');
  });

  test('a backup that cannot be read still shows up', () {
    expect(customerStatus(damaged()), 'damaged');
    expect(isBelowMinimum(damaged()), isFalse);
    final newer = Customer.read(
      'x',
      const CloudCopy(content: {'schema': backupSchema + 1}, revision: 1),
    );
    expect(customerStatus(newer), 'newer app');
  });

  test('the last backup comes first', () {
    final all = newestFirst([
      person('none', 1, 1),
      person('old', 1, 1, at: DateTime(2026)),
      person('new', 1, 1, at: DateTime(2026, 2)),
    ]);
    expect(all.map((c) => c.uid), ['new', 'old', 'none']);
  });

  test('search looks in names, classes and subjects', () {
    final all = [arun(DateTime(2026, 3, 24, 9)), damaged()];
    expect(search(all, ' '), hasLength(2));
    for (final words in ['arun', 'cse', 'machine', 'UID-ARUN']) {
      expect(search(all, words).single.uid, 'uid-arun', reason: words);
    }
    expect(search(all, 'nobody'), isEmpty);
  });

  test('recorded classes are counted and listed, newest first', () {
    final copy = arun(DateTime(2026, 3, 24, 9)).copy!;
    expect(statusCounts(copy)[ClassStatus.attended], 1);
    expect(statusCounts(copy)[ClassStatus.skipped], 1);
    expect(historyOf(copy).first.status, ClassStatus.skipped);
  });
}
