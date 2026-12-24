/// The Firebase web app of the admin page. The two that are not in the repo
/// come from `admin.json`, with `--dart-define-from-file=admin.json`.
abstract final class AdminConfig {
  static const apiKey = String.fromEnvironment('FIREBASE_WEB_API_KEY');
  static const appId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const projectId = 'bunk-planner-3';
  static const senderId = '83962860749';
  static const authDomain = '$projectId.firebaseapp.com';
}
