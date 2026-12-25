/// Switches for parts of the design that are not ready yet.
abstract final class FeatureFlags {
  /// The login screen after the intro.
  static const login = true;

  /// Real Google sign in and backup.
  static const googleBackup = true;

  /// Reading timetable photos. On in every build, unless it is built with
  /// `--dart-define=PHOTO=false`. Then the button says that it is off.
  static const timetablePhoto = bool.fromEnvironment(
    'PHOTO',
    defaultValue: true,
  );
}
