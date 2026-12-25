import 'dart:convert';

import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/backup_status.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/timetable_copy.dart';
import 'package:bunk_planner/utils/backup_format.dart';
import 'package:bunk_planner/utils/backup_plan.dart';
import 'package:bunk_planner/utils/backup_words.dart';
import 'package:bunk_planner/utils/class_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/design_week.dart';

void main() {
  final start = DateTime(2026, 3, 23);

  TimetableCopy design({DateTime? now}) {
    final setup = designWeek(start);
    final book = AttendanceBook(
      subjects: setup.subjects,
      slots: setup.slots,
      periods: designPeriods,
    );
    book.apply(catchUp(book, now: now ?? DateTime(2026, 3, 25, 18)));
    return TimetableCopy(
      book: book,
      settings: AppSettings(
        minimum: 80,
        askAfterClass: true,
        personName: 'Ann',
        className: 'CSE B',
        semesterEnds: DateTime.utc(2026, 4, 30),
      ),
    );
  }

  Map<String, Object?> packed() =>
      (jsonDecode(backupText(design())) as Map).cast();

  Matcher refusedAs(BackupFault fault) =>
      throwsA(isA<BackupException>().having((e) => e.fault, 'fault', fault));

  test('everything comes back, with the same totals', () {
    final copy = design();
    final book = copy.book;
    final first = book.records.values.first;
    final last = book.records.values.last;
    final answered = markClass(
      book,
      last.id,
      ClassStatus.attended,
    )!.records.single;
    book.apply(
      BookChange(
        records: [
          first.withStatus(ClassStatus.onDuty),
          answered,
          ClassRecord(
            id: 'added/1',
            subjectId: book.subjects.last.id,
            date: DateTime.utc(2026, 3, 24),
            hours: 2,
            status: ClassStatus.skipped,
          ),
        ],
        marks: {
          DateTime.utc(2026, 3, 27): DayMark.dayOff,
          DateTime.utc(2026, 3, 30): DayMark.holiday,
        },
      ),
    );
    final back = readBackupText(backupText(copy));
    expect(backupText(back), backupText(copy));
    expect(back.settings.minimum, 80);
    expect(back.settings.semesterEnds, DateTime.utc(2026, 4, 30));
    expect(back.book.records[first.id]!.status, ClassStatus.onDuty);
    expect(back.book.records[first.id]!.isAnswered, false);
    expect(back.book.records[last.id]!.isAnswered, true);
    expect(back.book.records['added/1']!.slotId, null);
    expect(back.book.dayMarks, book.dayMarks);
    expect(back.book.periods, designPeriods);
    for (final subject in book.subjects) {
      final before = hoursOf(book, subject),
          after = hoursOf(back.book, subject);
      expect((after.attended, after.held), (before.attended, before.held));
    }
    expect(copyFacts(back), copyFacts(copy));
  });

  test('Firestore can store it: no list directly inside a list', () {
    void check(Object? value, {bool inList = false}) {
      if (value is List) {
        expect(inList, false);
        for (final item in value) {
          check(item, inList: true);
        }
      } else if (value is Map) {
        value.values.forEach(check);
      } else {
        expect(value, anyOf(isNull, isA<int>(), isA<String>(), isA<bool>()));
      }
    }

    check(packBackup(design()));
  });

  test('a whole semester is well under 200 KB', () {
    final semester = design(now: DateTime(2026, 7, 24, 18));
    expect(semester.book.records.length, greaterThan(400));
    expect(backupText(semester).length, lessThan(150 * 1024));
  });

  test('a newer format is refused', () {
    expect(
      () => unpackBackup({...packed(), 'schema': backupSchema + 1}),
      refusedAs(BackupFault.newer),
    );
  });

  test('damaged ones are refused', () {
    void refuses(void Function(Map<String, Object?> data) damage) {
      final data = packed();
      damage(data);
      expect(() => unpackBackup(data), refusedAs(BackupFault.damaged));
    }

    Map<Object?, Object?> first(Map<String, Object?> data, String list) =>
        (data[list]! as List).first as Map;

    refuses((d) => d.clear());
    refuses((d) => d.remove('rec'));
    refuses((d) => d['sub'] = 'text');
    refuses((d) => d['sub'] = <Object?>[]); // Classes of nobody.
    refuses((d) => (d['set']! as Map)['min'] = 75.5);
    refuses((d) => (d['set']! as Map)['min'] = 20);
    refuses((d) => first(d, 'sub')['a'] = 9999); // More than were held.
    refuses((d) => (d['sub']! as List).add(first(d, 'sub')));
    refuses((d) => first(d, 'slo')['b'] = 0);
    refuses((d) => first(d, 'slo')['s'] = 77);
    refuses((d) => first(d, 'rec')['t'] = 'maybe');
    refuses((d) => first(d, 'rec')['d'] = '2026-02-31');
    refuses((d) => first(d, 'rec')['h'] = 0);
  });

  test('time that passes is no change, a mark is', () {
    final now = DateTime(2026, 4, 2, 18);
    final saved = backupText(design());
    final phone = design(now: now);
    bool changed() => changedSince(readBackupText(saved), phone, now: now);
    expect(backupText(phone), isNot(saved));
    expect(changed(), false);
    final id = phone.book.records.keys.last;
    phone.book.apply(
      BookChange(
        records: [phone.book.records[id]!.withStatus(ClassStatus.skipped)],
      ),
    );
    expect(changed(), true);
  });

  test('a day off that was used up is no change', () {
    final saved = design();
    final friday = {DateTime.utc(2026, 3, 27): DayMark.dayOff};
    saved.book.apply(BookChange(marks: friday));
    final text = backupText(saved);
    final now = DateTime(2026, 3, 28, 9);
    final phone = readBackupText(text);
    phone.book.apply(catchUp(phone.book, now: now));
    expect(phone.book.dayMarks, isEmpty);
    expect(changedSince(readBackupText(text), phone, now: now), false);
  });

  test('the tables of the spec', () {
    BackupStep opening(bool phone, bool cloud) =>
        stepWhenOpening(phoneChanged: phone, cloudIsNewer: cloud);
    expect(opening(false, false), BackupStep.nothing);
    expect(opening(false, true), BackupStep.load);
    expect(opening(true, false), BackupStep.upload);
    expect(opening(true, true), BackupStep.ask);

    BackupStep first(bool phone, bool cloud, {bool other = false}) =>
        stepWhenSigningIn(
          phoneHasOne: phone,
          cloudHasOne: cloud,
          isOtherAccounts: other,
        );
    expect(first(true, false), BackupStep.upload);
    expect(first(false, true), BackupStep.load);
    expect(first(true, true), BackupStep.ask);
    expect(first(false, false), BackupStep.nothing);
    expect(first(true, false, other: true), BackupStep.askOtherAccount);
    expect(first(true, true, other: true), BackupStep.ask);
    expect(first(false, true, other: true), BackupStep.load);
  });

  test('words', () {
    final now = DateTime(2026, 3, 24, 21);
    String saved(DateTime at) => backupWords(BackupStatus.saved, at, now);
    expect(saved(DateTime(2026, 3, 24, 9, 12)), 'Google, today 9:12');
    expect(saved(DateTime(2026, 3, 23, 23)), 'Google, yesterday 11:00');
    expect(saved(DateTime(2026, 3, 2)), 'Google, 2 Mar');
    expect(backupWords(BackupStatus.off, null, now), 'off, sign in');
    expect(
      backupWords(BackupStatus.waiting, null, now),
      'waiting for internet',
    );
  });
}
