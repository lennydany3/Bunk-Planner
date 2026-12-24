enum BackupStatus {
  /// Signed out.
  off,
  working,
  saved,

  /// No internet, or the cloud did not answer.
  waiting,

  /// Someone has to say which timetable to keep.
  choosing,
  newerApp,
  damaged,
  tooBig,
  failed,
}
