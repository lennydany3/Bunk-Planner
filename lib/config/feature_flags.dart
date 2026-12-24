/// Switches for parts of the design that are not ready yet.
abstract final class FeatureFlags {
  /// The login screen after the intro.
  static const login = true;

  /// Real Google sign in and backup.
  static const googleBackup = true;

  /// "Upload timetable photo". Off until it was tried on a real phone:
  /// `flutter run --dart-define=PHOTO=true`.
  static const timetablePhoto = bool.fromEnvironment('PHOTO');
}
