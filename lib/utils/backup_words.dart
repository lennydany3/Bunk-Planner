/// The words about backups. Pure functions.
library;

import '../models/backup_status.dart';
import '../models/timetable_copy.dart';
import 'class_schedule.dart';
import 'dates.dart';

/// "today 9:12", "yesterday 9:12" or "24 Mar".
String momentWords(DateTime moment, DateTime now) {
  final days = dateOf(now).difference(dateOf(moment)).inDays;
  final time = clockTime(moment.hour * 60 + moment.minute);
  return switch (days) {
    0 => 'today $time',
    1 => 'yesterday $time',
    _ => dayAndMonth(moment),
  };
}

/// "today", "yesterday" or "24 Mar".
String dayWords(DateTime moment, DateTime now) =>
    switch (dateOf(now).difference(dateOf(moment)).inDays) {
      0 => 'today',
      1 => 'yesterday',
      _ => dayAndMonth(moment),
    };

/// For the Backup row in Profile, More.
String backupWords(BackupStatus status, DateTime? savedAt, DateTime now) =>
    switch (status) {
      BackupStatus.off => 'off, sign in',
      BackupStatus.working => 'saving',
      BackupStatus.saved when savedAt == null => 'Google, on',
      BackupStatus.saved => 'Google, ${momentWords(savedAt!, now)}',
      BackupStatus.waiting => 'waiting for internet',
      BackupStatus.choosing => 'pick one',
      BackupStatus.newerApp => 'update the app',
      BackupStatus.damaged => 'damaged, not used',
      BackupStatus.tooBig => 'too big',
      BackupStatus.failed => 'did not work',
    };

/// "5 subjects, 210 hours"
String copyFacts(TimetableCopy copy) {
  final count = copy.book.subjects.length;
  var hours = 0;
  for (final subject in copy.book.subjects) {
    hours += hoursOf(copy.book, subject).held;
  }
  return '$count ${count == 1 ? 'subject' : 'subjects'}, '
      '$hours ${hours == 1 ? 'hour' : 'hours'}';
}
