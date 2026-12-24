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
];
