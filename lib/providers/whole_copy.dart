part of 'attendance_provider.dart';

/// Everything at once, for the backup.
mixin _WholeCopy on ChangeNotifier, _SettingsChanges, _DaysOffChoice {
  AttendanceDatabase get _database;
  @override
  abstract AttendanceBook _book;

  /// Like [_save], but whoever asked hears about errors.
  Future<void> _saveOrThrow(Future<void> Function() write);

  /// When someone last changed something. Null if never.
  DateTime? get changedAt => _changedAt;
  int get timetableVersion => _timetableVersion;

  /// Not to be changed: it is the same book the screens show.
  TimetableCopy get wholeCopy =>
      TimetableCopy(book: _book, settings: _settings);

  /// Whether someone changed something since the [saved] copy.
  bool hasChangedSince(TimetableCopy saved) =>
      backup.changedSince(saved, wholeCopy, now: _now);

  /// Shows and saves [copy] instead. If the database refuses it, everything
  /// stays as it was and this throws.
  Future<void> replaceAll(TimetableCopy copy) async {
    final oldBook = _book, oldSettings = _settings;
    _show(copy.book, copy.settings);
    try {
      await _saveOrThrow(() => _database.replaceAll(copy.book));
    } catch (_) {
      _show(oldBook, oldSettings);
      notifyListeners();
      rethrow;
    }
    _save(() => _settingsService.save(copy.settings));
    refresh();
  }

  void _show(AttendanceBook book, AppSettings settings) {
    _book = book;
    _settings = settings;
    _picked = _savedDays.toSet();
  }
}
