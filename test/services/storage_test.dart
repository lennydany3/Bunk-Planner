import 'dart:io';

import 'package:bunk_planner/config/sample_data.dart';
import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/services/attendance_database.dart';
import 'package:bunk_planner/services/database_migrations.dart';
import 'package:bunk_planner/services/draft_service.dart';
import 'package:bunk_planner/services/settings_service.dart';
import 'package:bunk_planner/utils/class_schedule.dart';
import 'package:bunk_planner/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../support/design_week.dart';
import '../support/sqlite_for_tests.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2026, 3, 24, 9);
  final setup = sampleTimetable(now);
  final day = DateTime.utc(2026, 3, 24);
  final record = ClassRecord(
    id: '2026-03-24/4',
    subjectId: 4,
    date: day,
    hours: 2,
    status: ClassStatus.skipped,
    slotId: 4,
  );

  test('everything comes back after closing the database', () async {
    useSystemSqlite();
    final database = AttendanceDatabase();
    await database.saveTimetable(setup.subjects, setup.slots);
    await database.apply(
      BookChange(records: [record], marks: {day: DayMark.holiday}),
    );
    await database.close();

    final book = await AttendanceDatabase().load();
    expect(book.subjects.map((s) => s.name), [
      'DBMS',
      'Maths',
      'OS',
      'ML Lab',
      'Networks',
    ]);
    expect(book.subject(4).hoursPerClass, 2);
    expect(book.subject(1).startHeld, 49);
    expect(book.slots, hasLength(15));
    expect(book.slots.first.addedAt, now);
    final saved = book.records.values.single;
    expect(saved.status, ClassStatus.skipped);
    expect(saved.date, day);
    expect(saved.slotId, 4);
    expect(book.isHoliday(day), true);
  });

  test('changes replace and remove', () async {
    useSystemSqlite();
    final database = AttendanceDatabase();
    await database.saveTimetable(setup.subjects, setup.slots);
    await database.apply(BookChange(records: [record]));
    await database.apply(
      BookChange(records: [record.withStatus(ClassStatus.cancelled)]),
    );
    var book = await database.load();
    expect(book.records.values.single.status, ClassStatus.cancelled);
    await database.apply(BookChange(removedRecords: [record.id]));
    book = await database.load();
    expect(book.records, isEmpty);
  });

  test('a change is saved whole or not at all', () async {
    useSystemSqlite();
    final database = AttendanceDatabase();
    await database.saveTimetable(setup.subjects, setup.slots);
    final broken = ClassRecord(
      id: 'x',
      subjectId: 99, // Does not exist.
      date: day,
      hours: 1,
      status: ClassStatus.attended,
    );
    await expectLater(
      database.apply(BookChange(records: [record, broken])),
      throwsA(isA<DatabaseException>()),
    );
    expect((await database.load()).records, isEmpty);
  });

  test('two subjects cannot have the same name', () async {
    useSystemSqlite();
    await expectLater(
      AttendanceDatabase().saveTimetable(const [
        Subject(id: 1, name: 'Maths'),
        Subject(id: 2, name: 'maths'),
      ], const []),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('an older database is upgraded and keeps its data', () async {
    useSystemSqlite();
    final old = AttendanceDatabase();
    await old.saveTimetable(setup.subjects, setup.slots);
    await old.close();

    final newer = AttendanceDatabase(
      migrations: [
        ...databaseMigrations,
        ['ALTER TABLE subjects ADD COLUMN room TEXT'],
        ["UPDATE subjects SET room = 'B12'"],
      ],
    );
    expect((await newer.load()).subjects, hasLength(5));
    await newer.close();
    final db = await openDatabase(
      '${await getDatabasesPath()}/${old.fileName}',
    );
    expect(await db.getVersion(), databaseMigrations.length + 2);
    expect((await db.query('subjects')).first['room'], 'B12');
    await db.close();
  });

  test('version 1 is upgraded without changing a total', () async {
    useSystemSqlite();
    final path = '${await getDatabasesPath()}/bunk_planner.db';
    final old = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        for (final statement in databaseMigrations.first) {
          await db.execute(statement);
        }
      },
    );
    for (final (id, name, attended, held, hours) in [
      (1, 'Computer Networks', 39, 49, 1),
      (2, 'Communication Networks', 31, 40, 1),
      (3, 'ML Lab', 30, 36, 2),
      (4, 'Maths', 10, 10, 1),
    ]) {
      await old.insert('subjects', {
        'id': id,
        'name': name,
        'start_attended': attended,
        'start_held': held,
        'hours_per_class': hours,
        'position': id,
      });
      await old.insert('slots', {
        'id': id,
        'subject_id': id,
        'weekday': 2,
        'start_minute': 480 + 120 * id,
        'end_minute': 480 + 120 * id + 60 * hours,
        'added_at': now.toIso8601String(),
      });
    }
    final marks = [
      ('2026-03-24/1', 1, 1, 1, 'attended'),
      ('2026-03-24/3', 3, 3, 2, 'skipped'),
      ('2026-03-24/9', 2, 9, 1, 'attended'), // Its class is gone.
      ('added/1', 1, null, 1, 'skipped'),
      ('2026-03-31/3', 3, 3, 2, 'cancelled'),
    ];
    for (final (id, subject, slot, hours, status) in marks) {
      await old.insert('records', {
        'id': id,
        'subject_id': subject,
        'date': '2026-03-24',
        'slot_id': slot,
        'hours': hours,
        'status': status,
      });
    }
    await old.insert('day_marks', {'date': '2026-03-26', 'kind': 'dayOff'});
    await old.close();

    final database = AttendanceDatabase();
    final book = await database.load();
    (int, int) total(int id) {
      final hours = hoursOf(book, book.subject(id));
      return (hours.attended, hours.held);
    }

    // Worked out by hand from the rows above.
    expect(total(1), (40, 51));
    expect(total(2), (32, 41));
    expect(total(3), (30, 38));
    expect(total(4), (10, 10));
    expect(book.subjects.map((s) => s.code), ['CN', 'CN2', 'ML', 'Maths']);
    expect(book.slots.map((s) => s.hours), [1, 1, 2, 1]);
    expect(book.usualHours(book.subject(3)), 2);
    expect(book.records, hasLength(5));
    expect(book.records['2026-03-24/3']!.startMinute, 840);
    expect(book.records['2026-03-24/3']!.endMinute, 960);
    expect(book.records['2026-03-24/9']!.startMinute, null);
    expect(book.dayMarks, hasLength(1));
    expect(book.periods, isEmpty);
    await database.close();
  });

  test('version 2 keeps every record, and then takes on duty', () async {
    useSystemSqlite();
    final old = AttendanceDatabase(
      migrations: databaseMigrations.sublist(0, 2),
    );
    await old.saveTimetable(setup.subjects, setup.slots);
    ClassRecord record(int day, ClassStatus status, {int? slot, int? start}) =>
        ClassRecord(
          id: 'r$day',
          subjectId: setup.subjects.first.id,
          date: DateTime.utc(2026, 3, day),
          hours: day,
          status: status,
          slotId: slot,
          startMinute: start,
          endMinute: start == null ? null : start + 50,
        );
    await old.close();
    // Written like version 2 did, without the columns that came later.
    final db = await openDatabase(
      '${await getDatabasesPath()}/${old.fileName}',
    );
    for (final r in [
      record(1, ClassStatus.attended, slot: 1, start: 600),
      record(2, ClassStatus.skipped),
      record(3, ClassStatus.cancelled, slot: 2),
    ]) {
      await db.insert('records', {
        'id': r.id,
        'subject_id': r.subjectId,
        'date': dateKey(r.date),
        'slot_id': r.slotId,
        'hours': r.hours,
        'status': r.status.name,
        'start_minute': r.startMinute,
        'end_minute': r.endMinute,
      });
    }
    await db.close();

    final database = AttendanceDatabase();
    List<Object?> fields(ClassRecord r) => [
      r.id, r.subjectId, r.date, r.slotId, //
      r.hours, r.status, r.startMinute, r.endMinute,
    ];
    final first = setup.subjects.first.id;
    expect((await database.load()).records.values.map(fields), <List<Object?>>[
      [
        'r1',
        first,
        DateTime.utc(2026, 3),
        1,
        1,
        ClassStatus.attended,
        600,
        650,
      ],
      [
        ...['r2', first, DateTime.utc(2026, 3, 2), null],
        ...[2, ClassStatus.skipped, null, null],
      ],
      [
        ...['r3', first, DateTime.utc(2026, 3, 3), 2],
        ...[3, ClassStatus.cancelled, null, null],
      ],
    ]);
    // Nobody was asked back then.
    expect(
      (await database.load()).records.values.any((r) => r.isAnswered),
      false,
    );
    await database.apply(BookChange(records: [record(2, ClassStatus.onDuty)]));
    await database.close();
    final again = await AttendanceDatabase().load();
    expect(again.records['r2']!.status, ClassStatus.onDuty);
  });

  test('replacing everything works fully or not at all', () async {
    useSystemSqlite();
    final database = AttendanceDatabase();
    await database.saveTimetable(setup.subjects, setup.slots);
    await database.apply(
      BookChange(
        periods: designPeriods,
        marks: {DateTime.utc(2026, 3, 26): DayMark.holiday},
      ),
    );
    final before = await database.load();
    const maths = Subject(id: 7, name: 'Maths', code: 'M');
    final record = ClassRecord(
      id: 'added/1',
      subjectId: 7,
      date: DateTime.utc(2026, 3, 24),
      hours: 1,
      status: ClassStatus.onDuty,
    );
    // The last row is refused: a second subject with the same name.
    await expectLater(
      database.replaceAll(
        AttendanceBook(
          subjects: const [
            maths,
            Subject(id: 8, name: 'maths'),
          ],
          records: {record.id: record},
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );
    var now = await database.load();
    expect(now.subjects.length, before.subjects.length);
    expect(now.slots.length, before.slots.length);
    expect(now.periods, before.periods);
    expect(now.dayMarks, before.dayMarks);

    await database.replaceAll(
      AttendanceBook(subjects: const [maths], records: {record.id: record}),
    );
    now = await database.load();
    expect(now.subjects.single.name, 'Maths');
    expect(now.slots, isEmpty);
    expect(now.periods, isEmpty);
    expect(now.dayMarks, isEmpty);
    expect(now.records.values.single.status, ClassStatus.onDuty);
    await database.close();
  });

  test('periods, codes and hours come back', () async {
    useSystemSqlite();
    final database = AttendanceDatabase();
    await database.saveTimetable(setup.subjects, setup.slots);
    await database.apply(const BookChange(periods: designPeriods));
    var book = await database.load();
    expect(book.periods, designPeriods);
    expect(book.subject(4).code, 'ML');
    expect(book.slots.where((s) => s.hours == 2), hasLength(2));
    await database.apply(BookChange(periods: designPeriods.sublist(2)));
    book = await database.load();
    expect(book.periods, designPeriods.sublist(2));
    await database.close();
  });

  test('a draft comes back and can be forgotten', () async {
    SharedPreferences.setMockInitialValues({});
    await DraftService().save('text');
    expect(await DraftService().load(), 'text');
    await DraftService().save(null);
    expect(await DraftService().load(), null);
  });

  test('delete everything removes the file and starts clean', () async {
    final folder = useSystemSqlite();
    final database = AttendanceDatabase();
    await database.saveTimetable(setup.subjects, setup.slots);
    await database.apply(BookChange(records: [record]));
    expect(folder.listSync().whereType<File>(), isNotEmpty);
    await database.deleteEverything();
    expect(folder.listSync(), isEmpty);
    final book = await database.load();
    expect(book.subjects, isEmpty);
    expect(book.records, isEmpty);
  });

  test('settings come back, and can be deleted', () async {
    SharedPreferences.setMockInitialValues({});
    final service = SettingsService();
    await service.save(
      AppSettings(
        minimum: 80,
        askAfterClass: false,
        warnWhenLow: false,
        introDone: true,
        personName: 'Someone',
        className: 'CSE-A',
        semesterEnds: DateTime.utc(2026, 4, 30),
      ),
    );
    var settings = await service.load();
    expect(settings.minimum, 80);
    expect(settings.askAfterClass, false);
    expect(settings.warnWhenLow, false);
    expect(settings.introDone, true);
    expect(settings.personName, 'Someone');
    expect(settings.semesterEnds, DateTime.utc(2026, 4, 30));

    await service.deleteEverything();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
    settings = await service.load();
    expect(settings.minimum, 75);
    expect(settings.introDone, false);
  });
}
