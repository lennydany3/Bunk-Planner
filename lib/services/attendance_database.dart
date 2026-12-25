import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/class_slot.dart';
import '../models/period.dart';
import '../models/subject.dart';
import '../utils/dates.dart';
import 'database_migrations.dart';

/// Subjects, weekly classes, class records and marked days.
class AttendanceDatabase {
  AttendanceDatabase({
    this.fileName = 'bunk_planner.db',
    this.migrations = databaseMigrations,
    this.isShared = true,
  });

  /// Off for code that runs next to the app. It gets a connection of its own,
  /// so closing it does not close the one of the app.
  final bool isShared;

  final String fileName;
  final List<List<String>> migrations;
  Future<Database>? _open;

  static const _mostAttempts = 40;
  static const _betweenAttempts = Duration(milliseconds: 50);

  /// Runs [action] on its own, so nobody else writes in between. The app and
  /// the background code can want that at the same moment. Then one of them
  /// tries again.
  Future<T> _alone<T>(Future<T> Function(Transaction txn) action) async {
    for (var attempt = 1; ; attempt++) {
      try {
        final db = await _database;
        return await db.transaction(action);
      } on DatabaseException catch (error) {
        final isLocked = '$error'.contains('database is locked');
        if (!isLocked || attempt == _mostAttempts) rethrow;
        await Future<void>.delayed(_betweenAttempts);
      }
    }
  }

  /// Opening that failed is tried again the next time.
  Future<Database> get _database async {
    final open = _open ??= _openDatabase();
    try {
      return await open;
    } on DatabaseException {
      if (_open == open) _open = null;
      rethrow;
    }
  }

  Future<String> get _path async => join(await getDatabasesPath(), fileName);

  Future<Database> _openDatabase() async => openDatabase(
    await _path,
    version: migrations.length,
    singleInstance: isShared,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, version) => _migrate(db, 0, version),
    onUpgrade: _migrate,
  );

  Future<void> _migrate(Database db, int from, int to) async {
    for (var version = from + 1; version <= to; version++) {
      for (final statement in migrations[version - 1]) {
        await db.execute(statement);
      }
      await databaseSteps[version]?.call(db);
    }
  }

  Future<AttendanceBook> load() => _alone(_read);

  static Future<AttendanceBook> _read(DatabaseExecutor db) async {
    final subjects = await db.query('subjects', orderBy: 'position, id');
    final slots = await db.query('slots', orderBy: 'weekday, start_minute, id');
    final periods = await db.query('periods', orderBy: 'position');
    final records = await db.query('records');
    final marks = await db.query('day_marks');
    return AttendanceBook(
      subjects: [
        for (final row in subjects)
          Subject(
            id: row['id']! as int,
            name: row['name']! as String,
            code: row['code']! as String,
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
            hours: row['hours']! as int,
          ),
      ],
      periods: [
        for (final row in periods)
          Period(row['start_minute']! as int, row['end_minute']! as int),
      ],
      records: {
        for (final row in records)
          row['id']! as String: ClassRecord(
            id: row['id']! as String,
            subjectId: row['subject_id']! as int,
            date: parseDateKey(row['date']! as String),
            slotId: row['slot_id'] as int?,
            startMinute: row['start_minute'] as int?,
            endMinute: row['end_minute'] as int?,
            hours: row['hours']! as int,
            status: ClassStatus.values.byName(row['status']! as String),
            isAnswered: row['answered'] == 1,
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
    'code': subject.code,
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
    'hours': slot.hours,
    'added_at': slot.addedAt.toIso8601String(),
  };

  static Map<String, Object?> _recordRow(ClassRecord record) => {
    'id': record.id,
    'subject_id': record.subjectId,
    'date': dateKey(record.date),
    'slot_id': record.slotId,
    'hours': record.hours,
    'status': record.status.name,
    'start_minute': record.startMinute,
    'end_minute': record.endMinute,
    'answered': record.isAnswered ? 1 : 0,
  };

  /// Replaces all subjects and weekly classes. Records and periods go with
  /// them.
  Future<void> saveTimetable(List<Subject> subjects, List<ClassSlot> slots) =>
      _alone((txn) async {
        final batch = txn.batch()
          ..delete('subjects')
          ..delete('periods');
        for (final (i, subject) in subjects.indexed) {
          batch.insert('subjects', {..._subjectRow(subject), 'position': i});
        }
        for (final slot in slots) {
          batch.insert('slots', _slotRow(slot));
        }
        await batch.commit(noResult: true);
      });

  /// Replaces everything, or nothing if one row is refused.
  Future<void> replaceAll(AttendanceBook book) => _alone((txn) async {
    final batch = txn.batch()
      ..delete('subjects')
      ..delete('periods')
      ..delete('day_marks');
    for (final (i, subject) in book.subjects.indexed) {
      batch.insert('subjects', {..._subjectRow(subject), 'position': i});
    }
    await batch.commit(noResult: true);
    await _write(
      txn,
      BookChange(
        slots: book.slots,
        periods: book.periods,
        records: [...book.records.values],
        marks: book.dayMarks,
      ),
    );
  });

  Future<void> apply(BookChange change) => _alone((txn) => _write(txn, change));

  /// Reads, decides and writes with nobody else writing in between.
  Future<void> change(BookChange Function(AttendanceBook book) decide) =>
      _alone((txn) async {
        final change = decide(await _read(txn));
        if (!change.isEmpty) await _write(txn, change);
      });

  static Future<void> _write(Transaction txn, BookChange change) async {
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
    if (change.periods case final periods?) {
      batch.delete('periods');
      for (final (i, period) in periods.indexed) {
        batch.insert('periods', {
          'position': i,
          'start_minute': period.startMinute,
          'end_minute': period.endMinute,
        });
      }
    }
    for (final id in change.removedRecords) {
      batch.delete('records', where: 'id = ?', whereArgs: [id]);
    }
    for (final record in change.records) {
      batch.insert(
        'records',
        _recordRow(record),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (final record in change.caughtUp) {
      batch.insert(
        'records',
        _recordRow(record),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    for (final date in change.removedMarks) {
      batch.delete('day_marks', where: 'date = ?', whereArgs: [dateKey(date)]);
    }
    for (final MapEntry(key: date, value: mark) in change.marks.entries) {
      batch.insert('day_marks', {
        'date': dateKey(date),
        'kind': mark.name,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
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
