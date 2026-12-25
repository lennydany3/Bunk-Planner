part of 'attendance_provider.dart';

/// The classes of today: which one is in focus, marking them, and asking about
/// them.
mixin _TodayMarks on ChangeNotifier, _DaysOffChoice {
  AttendanceResult _resultOf(Subject subject, {int? hours, String? except});
  void refresh();

  int? _focusedSlot;

  bool get isHolidayToday => _book.isHoliday(_today);

  void setHolidayToday({required bool isHoliday}) {
    setHoliday(_today, isHoliday: isHoliday);
    refresh(); // Classes that ended meanwhile count again.
  }

  String get weekday => shortWeekdayName(_today);

  List<TodayClass> get today => [
    for (final slot in schedule.slotsOn(
      _book,
      _today,
      semesterEnds: _settings.semesterEnds,
    ))
      _todayClass(slot),
  ];

  TodayClass _todayClass(ClassSlot slot) {
    final id = schedule.slotRecordId(_today, slot.id);
    final record = _book.records[id];
    return TodayClass(
      slot: slot,
      subject: _book.subject(slot.subjectId),
      recordId: id,
      status: record?.status,
      isOver: !momentOn(_today, slot.endMinute).isAfter(_now),
      isAnswered: record?.isAnswered ?? false,
    );
  }

  /// The class in focus: the tapped one, or else the next one to end. Null
  /// without classes today.
  TodayClass? get focused {
    final classes = today;
    if (classes.isEmpty) return null;
    for (final c in classes) {
      if (c.slot.id == _focusedSlot) return c;
    }
    return classes.firstWhere(
      (c) => momentOn(_today, c.slot.endMinute).isAfter(_now),
      orElse: () => classes.last,
    );
  }

  void focusOn(TodayClass c) {
    _focusedSlot = c.slot.id;
    notifyListeners();
  }

  /// The answer for one class, with its own hours. If it already counts as
  /// attended, this is what it was before, because skipping would change that.
  AttendanceResult resultForClass(TodayClass c) => _resultOf(
    c.subject,
    hours: c.slot.hours,
    except: c.status == ClassStatus.attended ? c.recordId : null,
  );

  /// What skipping this class would lead to. Null if it is over or marked.
  AttendanceResult? resultAfterSkip(TodayClass c) => c.canBeSkipped
      ? calculateAfterSkip(
          resultForClass(c),
          hours: c.slot.hours,
          minimum: _settings.minimum,
        )
      : null;

  void skip(TodayClass c) => mark(c, ClassStatus.skipped);

  /// Takes back the answer for a class. One that ended counts as attended by
  /// itself again, unless it was over before it was added.
  void undoMark(TodayClass c) {
    _focusedSlot = c.slot.id;
    _apply(
      schedule.isHeld(c.slot, _today, _now)
          ? BookChange(
              records: [
                schedule.recordFor(c.slot, _today, ClassStatus.attended),
              ],
            )
          : BookChange(removedRecords: [c.recordId]),
    );
  }

  void mark(TodayClass c, ClassStatus status) {
    _focusedSlot = c.slot.id;
    final change = schedule.markClass(
      _book,
      c.recordId,
      status,
      semesterEnds: _settings.semesterEnds,
    );
    if (change != null) _apply(change);
  }

  /// Classes on a holiday do not count at all.
  void setHoliday(DateTime date, {required bool isHoliday}) => _apply(
    isHoliday
        ? BookChange(marks: {date: DayMark.holiday})
        : BookChange(removedMarks: [date]),
    evenIfEmpty: true,
  );

  // Notifications.

  /// To ask in the coming days, or none while the switch is off.
  List<Question> get questions => _settings.askAfterClass
      ? questionsToAsk(_book, now: _now, semesterEnds: _settings.semesterEnds)
      : const [];

  /// About a class that ended: may its question still be there?
  bool isStillAsked(String recordId) =>
      _settings.askAfterClass &&
      plan.isStillAsked(
        _book,
        recordId,
        now: _now,
        semesterEnds: _settings.semesterEnds,
      );

  /// Puts a class in focus on Today. Returns false if it is not today.
  bool focusOnRecord(String recordId) {
    final found = schedule.classOf(
      _book,
      recordId,
      semesterEnds: _settings.semesterEnds,
    );
    if (found == null || found.date != _today) return false;
    _focusedSlot = found.slot.id;
    notifyListeners();
    return true;
  }
}
