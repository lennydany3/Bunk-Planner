import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';
import '../models/timetable_data.dart';
import '../utils/attendance_calculator.dart';

/// Attendance, days off and settings for every screen.
///
/// Kept in memory for now. Phase 4 puts the database behind it.
class AttendanceProvider extends ChangeNotifier {
  AttendanceProvider(this.data, {this.signedIn = false});

  final TimetableData data;
  final bool signedIn;

  int _minimum = AppConstants.minimumDefault;
  int _focus = 0;
  bool _askAfterClass = true;
  bool _warnWhenLow = true;
  bool _daysSaved = false;
  final Set<int> _skipped = {};
  final Set<int> _picked = {};

  /// Classes added by hand per subject.
  final Map<String, ({int attended, int missed})> _added = {};

  int get minimum => _minimum;
  bool get askAfterClass => _askAfterClass;
  bool get warnWhenLow => _warnWhenLow;

  List<String> get subjects => data.subjects.keys.toList();

  // Today.

  /// Index of the class in focus.
  int get focus => _focus;

  bool isSkipped(int classIndex) => _skipped.contains(classIndex);

  void focusOn(int classIndex) {
    _focus = classIndex;
    notifyListeners();
  }

  void skipFocused() {
    _skipped.add(_focus);
    notifyListeners();
  }

  void undoFocused() {
    _skipped.remove(_focus);
    notifyListeners();
  }

  // Subjects.

  AttendanceResult resultFor(String subject) {
    final hours = _hoursOf(subject);
    return calculateAttendance(
      attended: hours.attended,
      held: hours.held,
      minimum: _minimum,
      hoursPerClass: hours.hoursPerClass,
    );
  }

  SubjectHours _hoursOf(String subject) {
    final start = data.subjects[subject]!;
    final size = start.hoursPerClass;
    final added = _added[subject] ?? (attended: 0, missed: 0);
    final skipped = _skipped
        .where((i) => data.today[i].subject == subject)
        .length;
    return SubjectHours(
      attended: start.attended + added.attended * size,
      held: start.held + (added.attended + added.missed + skipped) * size,
      hoursPerClass: size,
    );
  }

  void addClass(String subject, {required bool attended}) {
    final old = _added[subject] ?? (attended: 0, missed: 0);
    _added[subject] = attended
        ? (attended: old.attended + 1, missed: old.missed)
        : (attended: old.attended, missed: old.missed + 1);
    notifyListeners();
  }

  /// All subjects together.
  AttendanceResult get total {
    var attended = 0, held = 0;
    for (final subject in data.subjects.keys) {
      final hours = _hoursOf(subject);
      attended += hours.attended;
      held += hours.held;
    }
    return calculateAttendance(
      attended: attended,
      held: held,
      minimum: _minimum,
    );
  }

  // Days off.

  Set<int> get pickedDays => Set.unmodifiable(_picked);
  bool get daysSaved => _daysSaved;

  void toggleDay(int day) {
    if (!_picked.remove(day)) _picked.add(day);
    _daysSaved = false;
    notifyListeners();
  }

  void pickOnly(Set<int> days) {
    _picked
      ..clear()
      ..addAll(days);
    _daysSaved = false;
    notifyListeners();
  }

  void saveDays() {
    _daysSaved = true;
    notifyListeners();
  }

  DaysOffResult get daysOff => calculateDaysOff(
    subjects: _allHours,
    restOfToday: _restOfToday,
    days: _comingHours,
    picked: _picked,
    minimum: _minimum,
  );

  /// The largest smaller choice that stays safe, or null.
  Set<int>? get betterDaysOff => bestSmallerDaysOff(
    subjects: _allHours,
    restOfToday: _restOfToday,
    days: _comingHours,
    picked: _picked,
    minimum: _minimum,
  );

  Map<String, SubjectHours> get _allHours => {
    for (final subject in data.subjects.keys) subject: _hoursOf(subject),
  };

  List<Map<String, int>> get _comingHours => [
    for (final day in data.comingDays) day.hours,
  ];

  Map<String, int> get _restOfToday {
    final hours = <String, int>{};
    for (final (i, c) in data.today.indexed) {
      if (_skipped.contains(i)) continue;
      final size = data.subjects[c.subject]!.hoursPerClass;
      hours[c.subject] = (hours[c.subject] ?? 0) + size;
    }
    return hours;
  }

  // Settings.

  void raiseMinimum() => _setMinimum(_minimum + AppConstants.minimumStep);

  void lowerMinimum() => _setMinimum(_minimum - AppConstants.minimumStep);

  void _setMinimum(int value) {
    final next = value.clamp(
      AppConstants.minimumLowest,
      AppConstants.minimumHighest,
    );
    if (next == _minimum) return;
    _minimum = next;
    _daysSaved = false;
    notifyListeners();
  }

  void toggleAskAfterClass() {
    _askAfterClass = !_askAfterClass;
    notifyListeners();
  }

  void toggleWarnWhenLow() {
    _warnWhenLow = !_warnWhenLow;
    notifyListeners();
  }

  /// Back to how the app starts.
  void deleteEverything() {
    _minimum = AppConstants.minimumDefault;
    _focus = 0;
    _askAfterClass = true;
    _warnWhenLow = true;
    _daysSaved = false;
    _skipped.clear();
    _picked.clear();
    _added.clear();
    notifyListeners();
  }
}
