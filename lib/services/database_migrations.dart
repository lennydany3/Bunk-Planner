import 'package:sqflite/sqflite.dart';

import '../utils/subject_code.dart';

/// One entry per database version, each a list of statements.
///
/// Never change an entry that has been released. Add a new one instead: phones
/// with an older version then run only what they are missing.
const databaseMigrations = <List<String>>[
  // Version 1
  [
    '''
    CREATE TABLE subjects (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL COLLATE NOCASE UNIQUE,
      start_attended INTEGER NOT NULL CHECK (start_attended >= 0),
      start_held INTEGER NOT NULL CHECK (start_held >= start_attended),
      hours_per_class INTEGER NOT NULL CHECK (hours_per_class > 0),
      position INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE slots (
      id INTEGER PRIMARY KEY,
      subject_id INTEGER NOT NULL REFERENCES subjects (id) ON DELETE CASCADE,
      weekday INTEGER NOT NULL CHECK (weekday BETWEEN 1 AND 7),
      start_minute INTEGER NOT NULL,
      end_minute INTEGER NOT NULL CHECK (end_minute > start_minute),
      added_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE records (
      id TEXT PRIMARY KEY,
      subject_id INTEGER NOT NULL REFERENCES subjects (id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      slot_id INTEGER,
      hours INTEGER NOT NULL CHECK (hours > 0),
      status TEXT NOT NULL
        CHECK (status IN ('attended', 'skipped', 'cancelled'))
    )
    ''',
    '''
    CREATE TABLE day_marks (
      date TEXT PRIMARY KEY,
      kind TEXT NOT NULL CHECK (kind IN ('dayOff', 'holiday'))
    )
    ''',
  ],

  // Version 2: hours for each class, and a grid with periods. Totals only
  // depend on subjects and records.hours, which stay as they are.
  [
    "ALTER TABLE subjects ADD COLUMN code TEXT NOT NULL DEFAULT ''",
    '''
    ALTER TABLE slots
      ADD COLUMN hours INTEGER NOT NULL DEFAULT 1 CHECK (hours >= 1)
    ''',
    '''
    UPDATE slots SET hours =
      (SELECT hours_per_class FROM subjects WHERE subjects.id = subject_id)
    ''',
    'ALTER TABLE records ADD COLUMN start_minute INTEGER',
    'ALTER TABLE records ADD COLUMN end_minute INTEGER',
    '''
    UPDATE records SET
      start_minute =
        (SELECT slots.start_minute FROM slots WHERE slots.id = slot_id),
      end_minute = (SELECT slots.end_minute FROM slots WHERE slots.id = slot_id)
    ''',
    '''
    CREATE TABLE periods (
      position INTEGER PRIMARY KEY,
      start_minute INTEGER NOT NULL,
      end_minute INTEGER NOT NULL CHECK (end_minute > start_minute)
    )
    ''',
    // Codes are filled in next, see [databaseSteps].
    '''
    CREATE UNIQUE INDEX subject_codes ON subjects (code COLLATE NOCASE)
      WHERE code <> ''
    ''',
  ],

  // Version 3: on duty. SQLite cannot change a check, so the records move to a
  // new table. All of this is one transaction.
  [
    '''
    CREATE TABLE new_records (
      id TEXT PRIMARY KEY,
      subject_id INTEGER NOT NULL REFERENCES subjects (id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      slot_id INTEGER,
      hours INTEGER NOT NULL CHECK (hours > 0),
      status TEXT NOT NULL
        CHECK (status IN ('attended', 'skipped', 'cancelled', 'onDuty')),
      start_minute INTEGER,
      end_minute INTEGER
    )
    ''',
    '''
    INSERT INTO new_records (id, subject_id, date, slot_id, hours, status,
      start_minute, end_minute)
    SELECT id, subject_id, date, slot_id, hours, status,
      start_minute, end_minute FROM records
    ''',
    'DROP TABLE records',
    'ALTER TABLE new_records RENAME TO records',
  ],

  // Version 4: whether the user answered, or the class was only filled in.
  [
    '''
    ALTER TABLE records ADD COLUMN answered INTEGER NOT NULL DEFAULT 0
      CHECK (answered IN (0, 1))
    ''',
  ],
];

/// What SQL cannot do, by version. Runs right after the statements above.
const databaseSteps = <int, Future<void> Function(DatabaseExecutor db)>{
  2: _fillCodes,
};

Future<void> _fillCodes(DatabaseExecutor db) async {
  final codes = <String>[];
  for (final row in await db.query('subjects', orderBy: 'position, id')) {
    final code = uniqueCode(makeCode(row['name']! as String), codes);
    codes.add(code);
    await db.update(
      'subjects',
      {'code': code},
      where: 'id = ?',
      whereArgs: [row['id']],
    );
  }
}
