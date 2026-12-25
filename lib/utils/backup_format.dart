/// Turns a timetable into what the backup holds, and back. Pure functions.
library;

import 'dart:convert';

import '../config/app_constants.dart';
import '../models/app_settings.dart';
import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/class_slot.dart';
import '../models/period.dart';
import '../models/subject.dart';
import '../models/timetable_copy.dart';
import 'dates.dart';

/// Goes up when an older app could not read a backup any more.
const backupSchema = 1;

enum BackupFault { newer, damaged }

/// A backup that must not be loaded, and not be replaced by itself either.
class BackupException implements Exception {
  const BackupException(this.fault);

  final BackupFault fault;

  @override
  String toString() => 'BackupException: ${fault.name}';
}

/// Short names keep it small. Totals are never part of it. The order does not
/// depend on what was changed first, so equal timetables look equal.
Map<String, Object?> packBackup(TimetableCopy copy) {
  final TimetableCopy(:book, :settings) = copy;
  final slots = [...book.slots]..sort((a, b) => a.id.compareTo(b.id));
  final records = [...book.records.values]
    ..sort((a, b) => a.id.compareTo(b.id));
  final days = [...book.dayMarks.keys]..sort();
  return {
    'schema': backupSchema,
    'set': {
      'min': settings.minimum,
      'ask': settings.askAfterClass,
      'low': settings.warnWhenLow,
      'name': settings.personName,
      'class': settings.className,
      'ends': switch (settings.semesterEnds) {
        final date? => dateKey(date),
        null => null,
      },
    },
    'sub': [
      for (final s in book.subjects)
        {
          'i': s.id,
          'n': s.name,
          'c': s.code,
          'a': s.startAttended,
          'h': s.startHeld,
          'l': s.hoursPerClass,
        },
    ],
    'per': [
      for (final p in book.periods) {'a': p.startMinute, 'b': p.endMinute},
    ],
    'slo': [
      for (final s in slots)
        {
          'i': s.id,
          's': s.subjectId,
          'd': s.weekday,
          'a': s.startMinute,
          'b': s.endMinute,
          'h': s.hours,
          't': s.addedAt.toIso8601String(),
        },
    ],
    'rec': [
      for (final r in records)
        {
          'i': r.id,
          's': r.subjectId,
          'd': dateKey(r.date),
          'h': r.hours,
          't': r.status.name,
          'l': ?r.slotId,
          'a': ?r.startMinute,
          'b': ?r.endMinute,
          // Left out if not, like in backups from before this existed.
          if (r.isAnswered) 'y': true,
        },
    ],
    'day': [
      for (final day in days)
        {'d': dateKey(day), 'k': book.dayMarks[day]!.name},
    ],
  };
}

/// Equal for equal timetables.
String backupText(TimetableCopy copy) => jsonEncode(packBackup(copy));

TimetableCopy readBackupText(String text) =>
    unpackBackup((jsonDecode(text) as Map).cast<String, Object?>());

/// Checks everything, and throws a [BackupException] instead of giving back
/// something the database would refuse.
TimetableCopy unpackBackup(Map<String, Object?> data) {
  final schema = data['schema'];
  if (schema is int && schema > backupSchema) {
    throw const BackupException(BackupFault.newer);
  }
  try {
    _check(schema == backupSchema);
    return _unpack(data);
  } on BackupException {
    rethrow;
  } catch (_) {
    // A missing field, or one of another type.
    throw const BackupException(BackupFault.damaged);
  }
}

void _check(bool isRight) {
  if (!isRight) throw const BackupException(BackupFault.damaged);
}

void _checkTimes(int from, int to) =>
    _check(0 <= from && from < to && to <= 24 * 60);

DateTime _day(Object? key) {
  final date = parseDateKey(key! as String);
  _check(dateKey(date) == key);
  return date;
}

List<Map<Object?, Object?>> _rows(Map<String, Object?> data, String name) =>
    (data[name]! as List).cast<Map<Object?, Object?>>();

TimetableCopy _unpack(Map<String, Object?> data) {
  final set = data['set']! as Map;
  final minimum = set['min'] as int;
  _check(
    minimum >= AppConstants.minimumLowest &&
        minimum <= AppConstants.minimumHighest &&
        minimum % AppConstants.minimumStep == 0,
  );
  final settings = AppSettings(
    introDone: true,
    minimum: minimum,
    askAfterClass: set['ask'] as bool,
    warnWhenLow: set['low'] as bool,
    personName: set['name'] as String,
    className: set['class'] as String,
    semesterEnds: set['ends'] == null ? null : _day(set['ends']),
  );

  final ids = <int>{}, names = <String>{}, codes = <String>{};
  final subjects = <Subject>[];
  for (final row in _rows(data, 'sub')) {
    final id = row['i']! as int, name = row['n']! as String;
    final code = row['c']! as String;
    final attended = row['a']! as int, held = row['h']! as int;
    final hours = row['l']! as int;
    _check(ids.add(id) && names.add(name.toLowerCase()));
    _check(code.isEmpty || codes.add(code.toLowerCase()));
    _check(0 <= attended && attended <= held && hours > 0);
    subjects.add(
      Subject(
        id: id,
        name: name,
        code: code,
        startAttended: attended,
        startHeld: held,
        hoursPerClass: hours,
      ),
    );
  }

  final slotIds = <int>{};
  final slots = <ClassSlot>[];
  for (final row in _rows(data, 'slo')) {
    final id = row['i']! as int, subject = row['s']! as int;
    final weekday = row['d']! as int, hours = row['h']! as int;
    final from = row['a']! as int, to = row['b']! as int;
    _check(slotIds.add(id) && ids.contains(subject) && hours > 0);
    _check(1 <= weekday && weekday <= 7);
    _checkTimes(from, to);
    slots.add(
      ClassSlot(
        id: id,
        subjectId: subject,
        weekday: weekday,
        startMinute: from,
        endMinute: to,
        hours: hours,
        addedAt: DateTime.parse(row['t']! as String),
      ),
    );
  }

  final records = <String, ClassRecord>{};
  for (final row in _rows(data, 'rec')) {
    final id = row['i']! as String, subject = row['s']! as int;
    final hours = row['h']! as int;
    _check(!records.containsKey(id) && ids.contains(subject) && hours > 0);
    records[id] = ClassRecord(
      id: id,
      subjectId: subject,
      date: _day(row['d']),
      hours: hours,
      status: ClassStatus.values.byName(row['t']! as String),
      slotId: row['l'] as int?,
      startMinute: row['a'] as int?,
      endMinute: row['b'] as int?,
      isAnswered: row['y'] as bool? ?? false,
    );
  }

  final periods = <Period>[];
  for (final row in _rows(data, 'per')) {
    final from = row['a']! as int, to = row['b']! as int;
    _checkTimes(from, to);
    periods.add(Period(from, to));
  }

  return TimetableCopy(
    settings: settings,
    book: AttendanceBook(
      subjects: subjects,
      slots: slots,
      periods: periods,
      records: records,
      dayMarks: {
        for (final row in _rows(data, 'day'))
          _day(row['d']): DayMark.values.byName(row['k']! as String),
      },
    ),
  );
}
