/// Switches for parts of the design that are not ready yet.
abstract final class FeatureFlags {
  /// The login screen after the intro.
  static const login = true;

  /// Real Google sign in and backup. While off, the login button only says
  /// that backup is coming later.
  static const googleBackup = false;

  /// "Upload timetable photo".
  static const timetablePhoto = false;
}
