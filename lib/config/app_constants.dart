/// Fixed values that are not colours, text styles or routes.
abstract final class AppConstants {
  static const appName = 'Bunk';

  // The minimum attendance is a user setting. These are its limits.
  static const minimumLowest = 50;
  static const minimumHighest = 95;
  static const minimumStep = 5;
  static const minimumDefault = 75;

  /// Shows shared timetables. Built from `lib/main_share.dart`.
  static const siteUrl = String.fromEnvironment(
    'SITE_URL',
    defaultValue: 'https://bunk.ascendry-apps.workers.dev',
  );

  /// The landing page in `landing/`, which also has the legal pages.
  static const landingUrl = String.fromEnvironment(
    'LANDING_URL',
    defaultValue: 'https://bunk-app.ascendry-apps.workers.dev',
  );
  static const termsUrl = '$landingUrl/terms';
  static const privacyUrl = '$landingUrl/privacy';

  /// The Worker in `worker/` that reads timetable photos. Not a secret: it
  /// only answers people who are signed in.
  static const readerUrl = String.fromEnvironment(
    'READER_URL',
    defaultValue: 'https://bunk-planner-reader.ascendry-apps.workers.dev',
  );
}
