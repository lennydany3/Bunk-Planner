part of 'attendance_provider.dart';

/// The minimum, the switches and the details of the person.
mixin _SettingsChanges on ChangeNotifier {
  abstract AppSettings _settings;
  SettingsService get _settingsService;
  DateTime Function() get _clock;
  void _save(Future<void> Function() write);
  void refresh();

  DateTime? _changedAt;

  /// Goes up with every new version of the weekly timetable.
  int _timetableVersion = 0;

  /// Someone changed something, so it is not only time that passed.
  void _markChanged() {
    final now = _changedAt = _clock();
    _save(() => _settingsService.saveLastChange(now));
  }

  int get minimum => _settings.minimum;
  bool get askAfterClass => _settings.askAfterClass;
  bool get warnWhenLow => _settings.warnWhenLow;
  bool get introDone => _settings.introDone;
  String get personName => _settings.personName;
  String get className => _settings.className;
  DateTime? get semesterEnds => _settings.semesterEnds;

  void saveDetails({
    required String personName,
    required String className,
    required DateTime? semesterEnds,
  }) {
    _change(
      AppSettings(
        minimum: minimum,
        askAfterClass: askAfterClass,
        warnWhenLow: warnWhenLow,
        introDone: introDone,
        personName: personName.trim(),
        className: className.trim(),
        semesterEnds: semesterEnds,
      ),
    );
    refresh();
  }

  void raiseMinimum() => _setMinimum(minimum + AppConstants.minimumStep);

  void lowerMinimum() => _setMinimum(minimum - AppConstants.minimumStep);

  void _setMinimum(int value) {
    final next = value.clamp(
      AppConstants.minimumLowest,
      AppConstants.minimumHighest,
    );
    if (next != minimum) _change(_settings.copyWith(minimum: next));
  }

  void setAskAfterClass(bool value) {
    if (value == askAfterClass) return;
    _change(_settings.copyWith(askAfterClass: value));
  }

  void setWarnWhenLow(bool value) {
    if (value == warnWhenLow) return;
    _change(_settings.copyWith(warnWhenLow: value));
  }

  void _change(AppSettings settings) {
    _settings = settings;
    _markChanged();
    _save(() => _settingsService.save(settings));
    notifyListeners();
  }
}
