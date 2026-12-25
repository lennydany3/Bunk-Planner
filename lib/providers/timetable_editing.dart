part of 'attendance_provider.dart';

/// Entering and changing subjects and weekly classes. Past classes always stay
/// as they were.
mixin _TimetableEditing on ChangeNotifier, _DaysOffChoice, _SettingsChanges {
  // Subjects.

  int classesPerWeek(Subject subject) =>
      _book.slots.where((slot) => slot.subjectId == subject.id).length;

  bool isNameTaken(String name, {Subject? by}) {
    final wanted = name.trim().toLowerCase();
    return _book.subjects.any(
      (s) => s.id != by?.id && s.name.toLowerCase() == wanted,
    );
  }

  bool isCodeTaken(String code, {Subject? by}) {
    final wanted = code.trim().toLowerCase();
    return _book.subjects.any(
      (s) => s.id != by?.id && s.code.toLowerCase() == wanted,
    );
  }

  /// Hours of its shortest weekly class.
  int usualHours(Subject subject) => _book.usualHours(subject);

  /// Whether the new totals cannot be true for the classes already marked, so
  /// that saving them needs the history of [subject] to be cleared.
  bool contradictsHistory(
    Subject subject, {
    required int attended,
    required int held,
  }) {
    final (startAttended, startHeld) = _startFor(subject, attended, held);
    return startAttended < 0 || startAttended > startHeld;
  }

  /// Totals are starting numbers plus records, so only the first part can
  /// move.
  (int, int) _startFor(Subject subject, int attended, int held) {
    final now = schedule.hoursOf(_book, subject);
    return (
      attended - (now.attended - subject.startAttended),
      held - (now.held - subject.startHeld),
    );
  }

  /// [attended] and [held] are the totals as of now. If they contradict the
  /// classes already marked, nothing is saved unless [clearHistory] says that
  /// the user agreed to lose those. Returns whether it was saved.
  bool saveSubject({
    Subject? old,
    required String name,
    String? code,
    required int attended,
    required int held,
    bool clearHistory = false,
  }) {
    refresh();
    final id = old?.id ?? _nextId(_book.subjects.map((s) => s.id));
    var startAttended = attended, startHeld = held;
    final forgotten = <String>[];
    final slots = <ClassSlot>[];
    if (old != null) {
      if (!contradictsHistory(old, attended: attended, held: held)) {
        (startAttended, startHeld) = _startFor(old, attended, held);
      } else if (!clearHistory) {
        return false;
      } else {
        forgotten.addAll(
          _book.records.values.where((r) => r.subjectId == id).map((r) => r.id),
        );
        slots.addAll(
          _book.slots
              .where((slot) => slot.subjectId == id)
              .map((slot) => slot.copyWith(addedAt: _now)),
        );
      }
    }
    final others = _book.subjects.where((s) => s.id != id).map((s) => s.code);
    final wanted = code?.trim() ?? old?.code ?? '';
    _apply(
      BookChange(
        removedRecords: forgotten,
        slots: slots,
        subjects: [
          Subject(
            id: id,
            name: name.trim(),
            code: uniqueCode(wanted.isEmpty ? makeCode(name) : wanted, others),
            startAttended: startAttended,
            startHeld: startHeld,
            hoursPerClass: old?.hoursPerClass ?? 1,
          ),
        ],
      ),
    );
    return true;
  }

  /// Its classes and records go with it.
  void removeSubject(Subject subject) =>
      _apply(BookChange(removedSubjects: [subject.id]));

  // Weekly classes.

  /// The timetable as it is saved, ready to be changed.
  WeekDraft get savedWeek =>
      WeekDraft.of(slots: _book.slots, periods: _book.periods);

  /// Changes only what differs. Classes that stay the same keep their id, and
  /// past records stay.
  void saveWeek(WeekDraft week) {
    refresh();
    final subjects = <Subject>[];
    final ids = <int, int>{}; // From the draft to the real ones.
    var nextSubject = _nextId(_book.subjects.map((s) => s.id));
    for (final s in week.newSubjects) {
      final same = _book.subjects.where(
        (old) => old.name.toLowerCase() == s.name.toLowerCase(),
      );
      if (same.isNotEmpty) {
        ids[s.id] = same.first.id;
        continue;
      }
      final codes = [..._book.subjects, ...subjects].map((s) => s.code);
      final id = ids[s.id] = nextSubject++;
      subjects.add(
        Subject(id: id, name: s.name, code: uniqueCode(s.code, codes)),
      );
    }

    final gone = [..._book.slots];
    final added = <WeekClass>[];
    for (final draft in week.classes) {
      final c = draft.copyWith(subjectId: ids[draft.subjectId]);
      final i = gone.indexWhere((slot) => WeekClass.of(slot) == c);
      i < 0 ? added.add(c) : gone.removeAt(i);
    }

    var nextSlot = _nextId([
      ..._book.slots.map((slot) => slot.id),
      ..._book.records.values.map((r) => r.slotId ?? 0),
    ]);
    final slots = <ClassSlot>[];
    final records = <ClassRecord>[];
    final removedRecords = <String>[];
    final goneToday = gone.where((s) => s.weekday == _today.weekday).toList();
    for (final c in added) {
      // A class of today that only moved must count once, not twice or never.
      final i = c.weekday != _today.weekday
          ? -1
          : goneToday.indexWhere((s) => s.subjectId == c.subjectId);
      final was = i < 0 ? null : goneToday.removeAt(i);
      final slot = ClassSlot(
        id: nextSlot++,
        subjectId: c.subjectId,
        weekday: c.weekday,
        startMinute: c.startMinute,
        endMinute: c.endMinute,
        hours: c.hours,
        addedAt: was == null ? _now : _addedAtFor(c, was),
      );
      slots.add(slot);
      if (was == null) continue;
      final id = schedule.slotRecordId(_today, was.id);
      if (_book.records[id] case final record?) {
        final fresh = schedule.recordFor(
          slot,
          _today,
          record.status,
          isAnswered: record.isAnswered,
        );
        removedRecords.add(id);
        // What is over keeps its hours and time.
        records.add(
          _isOverToday(was.endMinute) ? record.on(slot, fresh.id) : fresh,
        );
      }
    }
    // Marked ahead of time, but the class is gone.
    for (final slot in goneToday) {
      final id = schedule.slotRecordId(_today, slot.id);
      if (!_isOverToday(slot.endMinute) && _book.records.containsKey(id)) {
        removedRecords.add(id);
      }
    }
    _timetableVersion++;
    _apply(
      BookChange(
        subjects: subjects,
        slots: slots,
        removedSlots: [for (final slot in gone) slot.id],
        periods: week.periods,
        records: records,
        removedRecords: removedRecords,
      ),
    );
    refresh();
  }

  bool _isOverToday(int minute) => !momentOn(_today, minute).isAfter(_now);

  /// Decides whether [c], which replaces [was] today, still has to count.
  DateTime _addedAtFor(WeekClass c, ClassSlot was) {
    if (_isOverToday(was.endMinute)) return momentOn(_today, c.endMinute);
    return _isOverToday(c.endMinute) ? momentOn(_today, c.startMinute) : _now;
  }

  static int _nextId(Iterable<int> used) =>
      used.fold(0, (a, b) => a > b ? a : b) + 1;
}
