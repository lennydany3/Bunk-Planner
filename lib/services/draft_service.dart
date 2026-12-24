import 'package:shared_preferences/shared_preferences.dart';

/// Keeps a timetable that is not finished yet, so closing the app loses
/// nothing.
class DraftService {
  static const _week = 'weekDraft';

  Future<String?> load() async =>
      (await SharedPreferences.getInstance()).getString(_week);

  /// Null forgets it.
  Future<void> save(String? draft) async {
    final prefs = await SharedPreferences.getInstance();
    draft == null
        ? await prefs.remove(_week)
        : await prefs.setString(_week, draft);
  }
}
