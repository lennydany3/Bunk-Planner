part of 'attendance_provider.dart';

/// Entering and changing subjects and weekly classes. Past classes always stay
/// as they were.
mixin _TimetableEditing on ChangeNotifier, _DaysOffChoice {
  void refresh();

  // Subjects.

  int classesPerWeek(Subject subject) =>
      _book.slots.where((slot) => slot.subjectId == subject.id).length;

  bool isNameTaken(String name, {Subject? by}) {
    final wanted = name.trim().toLowerCase();
    return _book.subjects.any(
      (s) => s.id != by?.id && s.name.toLowerCase() == wanted,
    );
  }

  /// [attended] and [held] are the totals as of now.
  void saveSubject({
    Subject? old,
    required String name,
    required int attended,
    required int held,
    required int hoursPerClass,
  }) {
    refresh();
    final id = old?.id ?? _nextId(_book.subjects.map((s) => s.id));
    var startAttended = attended, startHeld = held;
    final forgotten = <String>[];
    final slots = <ClassSlot>[];
    if (old != null) {
      // Totals are starting numbers plus records, so only the first part can
      // move.
      final now = schedule.hoursOf(_book, old);
      startAttended -= now.attended - old.startAttended;
      startHeld -= now.held - old.startHeld;
      if (startAttended < 0 || startAttended > startHeld) {
        // The records contradict the new totals. Trust the new totals.
        startAttended = attended;
        startHeld = held;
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
    _apply(
      BookChange(
        removedRecords: forgotten,
        slots: slots,
        subjects: [
          Subject(
            id: id,
            name: name.trim(),
            startAttended: startAttended,
            startHeld: startHeld,
            hoursPerClass: hoursPerClass,
          ),
        ],
      ),
    );
  }

  /// Its classes and records go with it.
  void removeSubject(Subject subject) =>
      _apply(BookChange(removedSubjects: [subject.id]));

  // Weekly classes.

  Subject subjectOf(ClassSlot slot) => _book.subject(slot.subjectId);

  /// Earliest first.
  List<ClassSlot> classesOn(int weekday) =>
      _book.slots.where((slot) => slot.weekday == weekday).toList()
        ..sort((a, b) => a.startMinute.compareTo(b.startMinute));

  void saveClass({
    ClassSlot? old,
    required Subject subject,
    required int weekday,
    required int startMinute,
    required int endMinute,
  }) {
    refresh();
    if (old != null &&
        old.subjectId == subject.id &&
        old.weekday == weekday &&
        old.startMinute == startMinute &&
        old.endMinute == endMinute) {
      return;
    }
    // A changed class is a new one, so the past keeps the old one.
    final id = _nextId([
      ..._book.slots.map((slot) => slot.id),
      ..._book.records.values.map((r) => r.slotId ?? 0),
    ]);
    _apply(
      BookChange(
        removedRecords: old == null ? const [] : _startedToday(old),
        removedSlots: [?old?.id],
        slots: [
          ClassSlot(
            id: id,
            subjectId: subject.id,
            weekday: weekday,
            startMinute: startMinute,
            endMinute: endMinute,
            addedAt: _now,
          ),
        ],
      ),
    );
  }

  void removeClass(ClassSlot slot) {
    refresh();
    _apply(
      BookChange(removedRecords: _startedToday(slot), removedSlots: [slot.id]),
    );
  }

  /// Today's record of [slot] if the class is not over, for example because it
  /// was skipped ahead of time.
  List<String> _startedToday(ClassSlot slot) {
    final id = schedule.slotRecordId(_today, slot.id);
    final isOver = !momentOn(_today, slot.endMinute).isAfter(_now);
    return isOver || !_book.records.containsKey(id) ? const [] : [id];
  }

  static int _nextId(Iterable<int> used) =>
      used.fold(0, (a, b) => a > b ? a : b) + 1;
}
