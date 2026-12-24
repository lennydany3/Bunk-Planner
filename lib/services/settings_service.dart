import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../utils/dates.dart';

class SettingsService {
  static const _minimum = 'minimum';
  static const _askAfterClass = 'askAfterClass';
  static const _warnWhenLow = 'warnWhenLow';
  static const _introDone = 'introDone';
  static const _personName = 'personName';
  static const _className = 'className';
  static const _semesterEnds = 'semesterEnds';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    // The background code may have an old copy.
    await prefs.reload();
    const start = AppSettings();
    final ends = prefs.getString(_semesterEnds);
    return AppSettings(
      minimum: prefs.getInt(_minimum) ?? start.minimum,
      askAfterClass: prefs.getBool(_askAfterClass) ?? start.askAfterClass,
      warnWhenLow: prefs.getBool(_warnWhenLow) ?? start.warnWhenLow,
      introDone: prefs.getBool(_introDone) ?? start.introDone,
      personName: prefs.getString(_personName) ?? start.personName,
      className: prefs.getString(_className) ?? start.className,
      semesterEnds: ends == null ? null : parseDateKey(ends),
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_minimum, settings.minimum);
    await prefs.setBool(_askAfterClass, settings.askAfterClass);
    await prefs.setBool(_warnWhenLow, settings.warnWhenLow);
    await prefs.setString(_personName, settings.personName);
    await prefs.setString(_className, settings.className);
    if (settings.semesterEnds case final date?) {
      await prefs.setString(_semesterEnds, dateKey(date));
    } else {
      await prefs.remove(_semesterEnds);
    }
    await prefs.setBool(_introDone, settings.introDone);
  }

  Future<void> deleteEverything() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
