/// What to do with the phone and the cloud. Pure functions.
library;

import '../models/timetable_copy.dart';
import 'backup_format.dart';
import 'class_schedule.dart';

enum BackupStep {
  nothing,
  upload,

  /// Replaces what is on the phone.
  load,

  /// Both have something the other one does not.
  ask,

  /// The phone has the timetable of another account.
  askOtherAccount,
}

/// For a phone that was backed up to this account before. [cloudIsNewer] when
/// another phone saved since.
BackupStep stepWhenOpening({
  required bool phoneChanged,
  required bool cloudIsNewer,
}) => switch ((phoneChanged, cloudIsNewer)) {
  (false, false) => BackupStep.nothing,
  (false, true) => BackupStep.load,
  (true, false) => BackupStep.upload,
  (true, true) => BackupStep.ask,
};

/// For the first time with this account.
BackupStep stepWhenSigningIn({
  required bool phoneHasOne,
  required bool cloudHasOne,
  required bool isOtherAccounts,
}) {
  if (phoneHasOne && isOtherAccounts && !cloudHasOne) {
    return BackupStep.askOtherAccount;
  }
  return switch ((phoneHasOne, cloudHasOne)) {
    (true, false) => BackupStep.upload,
    (false, true) => BackupStep.load,
    (true, true) => BackupStep.ask,
    (false, false) => BackupStep.nothing,
  };
}

/// Whether someone changed [phone] since the [saved] backup. Classes that only
/// counted by themselves since then are no change.
bool changedSince(
  TimetableCopy saved,
  TimetableCopy phone, {
  required DateTime now,
}) {
  final book = saved.book;
  book.apply(
    catchUp(book, now: now, semesterEnds: saved.settings.semesterEnds),
  );
  return backupText(saved) != backupText(phone);
}
