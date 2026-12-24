part of 'attendance_provider.dart';

/// Picking and saving days off.
mixin _DaysOffChoice on ChangeNotifier {
  AttendanceBook get _book;
  AppSettings get _settings;
  DateTime get _now;
  void _apply(BookChange change, {bool evenIfEmpty = false});

  /// Picked days, saved or not.
  Set<DateTime> _picked = {};

  DateTime get _today => dateOf(_now);

  /// Days that can be picked.
  List<DateTime> get comingDays => _coming.days;

  /// No classes are left this week, so [comingDays] are in the next one.
  bool get comingIsNextWeek => _coming.nextWeek;

  ({List<DateTime> days, bool nextWeek}) get _coming =>
      schedule.comingClassDays(
        _book,
        today: _today,
        semesterEnds: _settings.semesterEnds,
      );

  Iterable<DateTime> get _savedDays => _book.dayMarks.entries
      .where((e) => e.value == DayMark.dayOff)
      .map((e) => e.key);

  /// Indexes into [comingDays].
  Set<int> get pickedDays => {
    for (final (i, day) in comingDays.indexed)
      if (_picked.contains(day)) i,
  };

  bool get daysSaved =>
      _picked.isNotEmpty && setEquals(_picked, _savedDays.toSet());

  void toggleDay(int index) {
    final day = comingDays[index];
    _pick(
      _picked.contains(day) ? _picked.difference({day}) : {..._picked, day},
    );
  }

  void pickOnly(Set<int> indexes) {
    final days = comingDays;
    _pick({for (final i in indexes) days[i]});
  }

  /// A saved day that is no longer picked is given up at once. There is no
  /// button to save an empty choice.
  void _pick(Set<DateTime> days) {
    _picked = days;
    _apply(
      BookChange(
        removedMarks: _savedDays.where((d) => !days.contains(d)).toList(),
      ),
      evenIfEmpty: true,
    );
  }

  void saveDays() => _apply(
    BookChange(marks: {for (final day in _picked) day: DayMark.dayOff}),
  );

  void _forgetPastDays() {
    final days = comingDays.toSet();
    _picked = _picked.where(days.contains).toSet();
  }

  DaysOffResult get daysOff {
    final result = _daysOff;
    return DaysOffResult(result.outcome, [
      for (final s in result.subjects)
        DaysOffSubject(
          name: _book.subjects.firstWhere((b) => b.name == s.name).shortName,
          classesMissed: s.classesMissed,
          result: s.result,
        ),
    ]);
  }

  DaysOffResult get _daysOff => calculateDaysOff(
    subjects: _allHours,
    restOfToday: _hoursToCome(_today),
    days: [for (final day in comingDays) _hoursToCome(day)],
    picked: pickedDays,
    minimum: _settings.minimum,
  );

  /// The largest smaller choice that stays safe, or null.
  Set<int>? get betterDaysOff => bestSmallerDaysOff(
    subjects: _allHours,
    restOfToday: _hoursToCome(_today),
    days: [for (final day in comingDays) _hoursToCome(day)],
    picked: pickedDays,
    minimum: _settings.minimum,
  );

  Map<String, SubjectHours> get _allHours => {
    for (final subject in _book.subjects)
      subject.name: schedule.hoursOf(_book, subject),
  };

  Map<String, List<int>> _hoursToCome(DateTime day) => schedule.hoursToCome(
    _book,
    day,
    now: _now,
    semesterEnds: _settings.semesterEnds,
  );
}
