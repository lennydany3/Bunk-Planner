import 'dart:io';

import 'package:bunk_planner/config/sample_data.dart';
import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/services/attendance_database.dart';
import 'package:bunk_planner/services/database_migrations.dart';
import 'package:bunk_planner/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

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
    expect(await db.getVersion(), 3);
    expect((await db.query('subjects')).first['room'], 'B12');
    await db.close();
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
