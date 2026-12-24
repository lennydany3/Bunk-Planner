import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/class_slot.dart';
import '../models/subject.dart';
import '../utils/dates.dart';
import 'database_migrations.dart';

/// Subjects, weekly classes, class records and marked days.
class AttendanceDatabase {
  AttendanceDatabase({
    this.fileName = 'bunk_planner.db',
    this.migrations = databaseMigrations,
  });

  final String fileName;
  final List<List<String>> migrations;
  Future<Database>? _open;

  Future<Database> get _database => _open ??= _openDatabase();

  Future<String> get _path async => join(await getDatabasesPath(), fileName);

  Future<Database> _openDatabase() async => openDatabase(
    await _path,
    version: migrations.length,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, version) => _migrate(db, 0, version),
    onUpgrade: _migrate,
  );

  Future<void> _migrate(Database db, int from, int to) async {
    for (final step in migrations.sublist(from, to)) {
      for (final statement in step) {
        await db.execute(statement);
      }
    }
  }

  Future<AttendanceBook> load() async {
    final db = await _database;
    final subjects = await db.query('subjects', orderBy: 'position, id');
    final slots = await db.query('slots', orderBy: 'weekday, start_minute, id');
    final records = await db.query('records');
    final marks = await db.query('day_marks');
    return AttendanceBook(
      subjects: [
        for (final row in subjects)
          Subject(
            id: row['id']! as int,
            name: row['name']! as String,
            startAttended: row['start_attended']! as int,
            startHeld: row['start_held']! as int,
            hoursPerClass: row['hours_per_class']! as int,
          ),
      ],
      slots: [
        for (final row in slots)
          ClassSlot(
            id: row['id']! as int,
            subjectId: row['subject_id']! as int,
            weekday: row['weekday']! as int,
            startMinute: row['start_minute']! as int,
            endMinute: row['end_minute']! as int,
            addedAt: DateTime.parse(row['added_at']! as String),
          ),
      ],
      records: {
        for (final row in records)
          row['id']! as String: ClassRecord(
            id: row['id']! as String,
            subjectId: row['subject_id']! as int,
            date: parseDateKey(row['date']! as String),
            slotId: row['slot_id'] as int?,
            hours: row['hours']! as int,
            status: ClassStatus.values.byName(row['status']! as String),
          ),
      },
      dayMarks: {
        for (final row in marks)
          parseDateKey(row['date']! as String): DayMark.values.byName(
            row['kind']! as String,
          ),
      },
    );
  }

  static Map<String, Object?> _subjectRow(Subject subject) => {
    'id': subject.id,
    'name': subject.name,
    'start_attended': subject.startAttended,
    'start_held': subject.startHeld,
    'hours_per_class': subject.hoursPerClass,
  };

  static Map<String, Object?> _slotRow(ClassSlot slot) => {
    'id': slot.id,
    'subject_id': slot.subjectId,
    'weekday': slot.weekday,
    'start_minute': slot.startMinute,
    'end_minute': slot.endMinute,
    'added_at': slot.addedAt.toIso8601String(),
  };

  /// Replaces all subjects and weekly classes. Records go with them.
  Future<void> saveTimetable(
    List<Subject> subjects,
    List<ClassSlot> slots,
  ) async {
    final db = await _database;
    await db.transaction((txn) async {
      final batch = txn.batch()..delete('subjects');
      for (final (i, subject) in subjects.indexed) {
        batch.insert('subjects', {..._subjectRow(subject), 'position': i});
      }
      for (final slot in slots) {
        batch.insert('slots', _slotRow(slot));
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> apply(BookChange change) async {
    final db = await _database;
    await db.transaction((txn) async {
      for (final id in change.removedSubjects) {
        await txn.delete('subjects', where: 'id = ?', whereArgs: [id]);
      }
      for (final subject in change.subjects) {
        // Not a replace: that would take the subject's records along.
        final row = _subjectRow(subject);
        final changed = await txn.update(
          'subjects',
          row,
          where: 'id = ?',
          whereArgs: [subject.id],
        );
        // Ids only go up, so they also give the order.
        if (changed == 0) {
          await txn.insert('subjects', {...row, 'position': subject.id});
        }
      }
      final batch = txn.batch();
      for (final id in change.removedSlots) {
        batch.delete('slots', where: 'id = ?', whereArgs: [id]);
      }
      for (final slot in change.slots) {
        batch.insert(
          'slots',
          _slotRow(slot),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final id in change.removedRecords) {
        batch.delete('records', where: 'id = ?', whereArgs: [id]);
      }
      for (final record in change.records) {
        batch.insert('records', {
          'id': record.id,
          'subject_id': record.subjectId,
          'date': dateKey(record.date),
          'slot_id': record.slotId,
          'hours': record.hours,
          'status': record.status.name,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final date in change.removedMarks) {
        batch.delete(
          'day_marks',
          where: 'date = ?',
          whereArgs: [dateKey(date)],
        );
      }
      for (final MapEntry(key: date, value: mark) in change.marks.entries) {
        batch.insert('day_marks', {
          'date': dateKey(date),
          'kind': mark.name,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> close() async {
    final open = _open;
    _open = null;
    await (await open)?.close();
  }

  /// Removes the file itself, so nothing is left in it.
  Future<void> deleteEverything() async {
    await close();
    await deleteDatabase(await _path);
  }
}
