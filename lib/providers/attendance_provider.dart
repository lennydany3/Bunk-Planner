import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';
import '../models/app_settings.dart';
import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/class_slot.dart';
import '../models/shared_timetable.dart';
import '../models/subject.dart';
import '../models/timetable_setup.dart';
import '../models/timetable_copy.dart';
import '../models/today_class.dart';
import '../models/week_class.dart';
import '../services/attendance_database.dart';
import '../services/settings_service.dart';
import '../utils/attendance_calculator.dart';
import '../utils/backup_plan.dart' as backup;
import '../utils/class_schedule.dart' as schedule;
import '../utils/dates.dart';
import '../utils/dot_scene.dart';
import '../utils/notification_plan.dart';
import '../utils/notification_plan.dart' as plan;
import '../utils/semester_grid.dart' as grid;
import '../utils/subject_code.dart';
import '../utils/week_draft.dart';
import '../utils/timetable_of.dart';
import '../utils/week_view.dart';

part 'days_off_choice.dart';
part 'settings_changes.dart';
part 'timetable_editing.dart';
part 'today_marks.dart';
part 'week_look.dart';
part 'whole_copy.dart';

/// Attendance, days off and settings for every screen.
///
/// Changes show at once and are then saved one after the other.
class AttendanceProvider extends ChangeNotifier
    with
        _SettingsChanges,
        _DaysOffChoice,
        _TimetableEditing,
        _TodayMarks,
        _WeekLook,
        _WholeCopy {
  AttendanceProvider({
    required this._database,
    required this._settingsService,
    this._clock = DateTime.now,
    this._sample,
  });

  @override
  final AttendanceDatabase _database;
  @override
  final SettingsService _settingsService;
  @override
  final DateTime Function() _clock;

  /// Fills an empty app in debug builds.
  final TimetableSetup Function(DateTime now)? _sample;

  @override
  AttendanceBook _book = AttendanceBook();
  @override
  AppSettings _settings = const AppSettings();

  /// The moment all answers are for. Moves on with [refresh].
  @override
  late DateTime _now = _clock();
  Future<void> _writes = Future.value();

  /// Goes up with every change that is saved.
  int _version = 0;
  bool _isDisposed = false;

  List<Subject> get subjects => _book.subjects;

  /// Done once everything so far is saved.
  Future<void> get saved => _writes;

  Future<void> load() async {
    _settings = await _settingsService.load();
    _changedAt = await _settingsService.lastChange();
    _book = await _database.load();
    _picked = _savedDays.toSet();
    refresh();
  }

  /// Reads the database again, because a button on a notification may have
  /// changed it. Changes made meanwhile are not lost.
  Future<void> reload() async {
    int version;
    AttendanceBook book;
    DateTime? changedAt;
    do {
      await _writes;
      version = _version;
      book = await _database.load();
      changedAt = await _settingsService.lastChange();
    } while (version != _version && !_isDisposed);
    if (_isDisposed) return;
    _changedAt = changedAt;
    _book = book;
    refresh();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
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
      byItself: true,
    );
  }

  /// The time right now, also between two calls of [refresh].
  DateTime get now => _clock();

  /// When [refresh] has something new to do.
  DateTime get nextChange => schedule.nextChange(_book, _now);

  @override
  void _apply(
    BookChange change, {
    bool evenIfEmpty = false,
    bool byItself = false,
  }) {
    if (!change.isEmpty) {
      if (!byItself) _markChanged();
      _book.apply(change);
      _save(() => _database.apply(change));
    }
    _forgetPastDays();
    if (evenIfEmpty || !change.isEmpty) notifyListeners();
  }

  @override
  void _save(Future<void> Function() write) {
    _version++;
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

  @override
  Future<void> _saveOrThrow(Future<void> Function() write) {
    _version++;
    final done = _writes.then((_) => write());
    _writes = done.catchError((_) {});
    return done;
  }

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
    _timetableVersion++;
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
    _changedAt = null;
    _picked = {};
    _focusedSlot = null;
    _save(_database.deleteEverything);
    _save(_settingsService.deleteEverything);
    notifyListeners();
  }
}
