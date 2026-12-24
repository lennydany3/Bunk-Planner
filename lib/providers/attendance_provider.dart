import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';
import '../models/app_settings.dart';
import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/class_slot.dart';
import '../models/subject.dart';
import '../models/timetable_setup.dart';
import '../models/today_class.dart';
import '../models/week_class.dart';
import '../services/attendance_database.dart';
import '../services/settings_service.dart';
import '../utils/attendance_calculator.dart';
import '../utils/class_schedule.dart' as schedule;
import '../utils/dates.dart';
import '../utils/dot_scene.dart';
import '../utils/semester_grid.dart' as grid;
import '../utils/subject_code.dart';
import '../utils/week_draft.dart';
import '../utils/week_view.dart';

part 'days_off_choice.dart';
part 'settings_changes.dart';
part 'timetable_editing.dart';
part 'week_look.dart';

/// Attendance, days off and settings for every screen.
///
/// Changes show at once and are then saved one after the other.
class AttendanceProvider extends ChangeNotifier
    with _SettingsChanges, _DaysOffChoice, _TimetableEditing, _WeekLook {
  AttendanceProvider({
    required this._database,
    required this._settingsService,
    this._clock = DateTime.now,
    this._sample,
    this.signedIn = false,
  });

  final AttendanceDatabase _database;
  @override
  final SettingsService _settingsService;
  final DateTime Function() _clock;

  /// Fills an empty app in debug builds.
  final TimetableSetup Function(DateTime now)? _sample;
  final bool signedIn;

  @override
  AttendanceBook _book = AttendanceBook();
  @override
  AppSettings _settings = const AppSettings();

  /// The moment all answers are for. Moves on with [refresh].
  @override
  late DateTime _now = _clock();
  int? _focusedSlot;
  Future<void> _writes = Future.value();

  List<Subject> get subjects => _book.subjects;

  /// Done once everything so far is saved.
  Future<void> get saved => _writes;

  Future<void> load() async {
    _settings = await _settingsService.load();
    _book = await _database.load();
    _picked = _savedDays.toSet();
    refresh();
  }

  /// Counts the classes that ended since last time and moves to today.
  @override
  void refresh() {
    final before = _today;
    _now = _clock();
    if (_today != before) _focusedSlot = null;
    _apply(
      schedule.catchUp(_book, now: _now, semesterEnds: semesterEnds),
      evenIfEmpty: true,
    );
  }

  /// The time right now, also between two calls of [refresh].
  DateTime get now => _clock();

  /// When [refresh] has something new to do.
  DateTime get nextChange => schedule.nextChange(_book, _now);

  @override
  void _apply(BookChange change, {bool evenIfEmpty = false}) {
    if (!change.isEmpty) {
      _book.apply(change);
      _save(() => _database.apply(change));
    }
    _forgetPastDays();
    if (evenIfEmpty || !change.isEmpty) notifyListeners();
  }

  @override
  void _save(Future<void> Function() write) {
    _writes = _writes.then((_) => write()).catchError((
      Object error,
      StackTrace stack,
    ) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'attendance',
          context: ErrorDescription('while saving'),
        ),
      );
    });
  }

  // Today.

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
      semesterEnds: semesterEnds,
    ))
      TodayClass(
        slot: slot,
        subject: _book.subject(slot.subjectId),
        recordId: schedule.slotRecordId(_today, slot.id),
        status: _book.records[schedule.slotRecordId(_today, slot.id)]?.status,
      ),
  ];

  /// The class in focus: the tapped one, or else the next one to end. Null
  /// without classes today.
  @override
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

  void skip(TodayClass c) => mark(c, ClassStatus.skipped);

  /// Takes back a skip or a cancelled class.
  void undoMark(TodayClass c) {
    if (schedule.isHeld(c.slot, _today, _now)) {
      mark(c, ClassStatus.attended);
    } else {
      _focusedSlot = c.slot.id;
      _apply(BookChange(removedRecords: [c.recordId]));
    }
  }

  void mark(TodayClass c, ClassStatus status) {
    _focusedSlot = c.slot.id;
    final record = schedule.recordFor(c.slot, _today, status);
    _apply(BookChange(records: [record]));
  }

  /// Classes on a holiday do not count at all.
  void setHoliday(DateTime date, {required bool isHoliday}) => _apply(
    isHoliday
        ? BookChange(marks: {date: DayMark.holiday})
        : BookChange(removedMarks: [date]),
    evenIfEmpty: true,
  );

  // Subjects.

  AttendanceResult resultFor(Subject subject) => _resultOf(subject);

  /// Without [hours] for the shortest class of the subject.
  @override
  AttendanceResult _resultOf(Subject subject, {int? hours, String? except}) {
    final total = schedule.hoursOf(_book, subject, except: except);
    return calculateAttendance(
      attended: total.attended,
      held: total.held,
      minimum: minimum,
      hoursPerClass: hours ?? total.hoursPerClass,
    );
  }

  /// Adds a class that is not in the timetable.
  void addClass(Subject subject, {required bool attended}) {
    var stamp = _clock().microsecondsSinceEpoch;
    while (_book.records.containsKey('added/$stamp')) {
      stamp++;
    }
    final record = ClassRecord(
      id: 'added/$stamp',
      subjectId: subject.id,
      date: _today,
      hours: _book.usualHours(subject),
      status: attended ? ClassStatus.attended : ClassStatus.skipped,
    );
    _apply(BookChange(records: [record]));
  }

  /// The last class added by hand today, or null.
  String? _lastAdded(Subject subject) {
    final ids = [
      for (final r in _book.records.values)
        if (r.slotId == null && r.subjectId == subject.id && r.date == _today)
          r.id,
    ]..sort();
    return ids.lastOrNull;
  }

  bool canUndoAdded(Subject subject) => _lastAdded(subject) != null;

  void undoAdded(Subject subject) =>
      _apply(BookChange(removedRecords: [?_lastAdded(subject)]));

  /// All subjects together.
  AttendanceResult get total {
    var attended = 0, held = 0;
    for (final subject in subjects) {
      final hours = schedule.hoursOf(_book, subject);
      attended += hours.attended;
      held += hours.held;
    }
    return calculateAttendance(
      attended: attended,
      held: held,
      minimum: minimum,
    );
  }

  ({SemesterScene scene, int hoursPerSquare}) get semester =>
      grid.semesterGrid(_book, now: _now, semesterEnds: semesterEnds);

  /// The app opens on Today from now on.
  void finishIntro() {
    if (_sample case final sample? when subjects.isEmpty) {
      replaceTimetable(sample(_clock()));
    }
    _change(_settings.copyWith(introDone: true));
  }

  /// Starts over with a new timetable and its starting numbers.
  void replaceTimetable(TimetableSetup setup) {
    _book = AttendanceBook(subjects: setup.subjects, slots: setup.slots);
    _picked = {};
    _save(() => _database.saveTimetable(setup.subjects, setup.slots));
    saveDetails(
      personName: setup.personName,
      className: setup.className,
      semesterEnds: setup.semesterEnds,
    );
  }

  /// Deletes the database, the settings and everything in memory.
  void deleteEverything() {
    _book = AttendanceBook();
    _settings = const AppSettings();
    _picked = {};
    _focusedSlot = null;
    _save(_database.deleteEverything);
    _save(_settingsService.deleteEverything);
    notifyListeners();
  }
}
