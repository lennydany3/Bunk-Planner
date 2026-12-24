import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';
import '../models/app_settings.dart';
import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/subject.dart';
import '../models/timetable_setup.dart';
import '../models/today_class.dart';
import '../services/attendance_database.dart';
import '../services/settings_service.dart';
import '../utils/attendance_calculator.dart';
import '../utils/class_schedule.dart' as schedule;
import '../utils/dates.dart';
import '../utils/dot_scene.dart';
import '../utils/semester_grid.dart' as grid;

part 'days_off_choice.dart';

/// Attendance, days off and settings for every screen.
///
/// Changes show at once and are then saved one after the other.
class AttendanceProvider extends ChangeNotifier with _DaysOffChoice {
  AttendanceProvider({
    required this._database,
    required this._settingsService,
    this._clock = DateTime.now,
    this._sample,
    this.signedIn = false,
  });

  final AttendanceDatabase _database;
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

  int get minimum => _settings.minimum;
  bool get askAfterClass => _settings.askAfterClass;
  bool get warnWhenLow => _settings.warnWhenLow;
  bool get introDone => _settings.introDone;
  String get personName => _settings.personName;
  String get className => _settings.className;
  DateTime? get semesterEnds => _settings.semesterEnds;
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

  /// The answer for one class. If it already counts as attended, this is what
  /// it was before, because skipping would change that.
  AttendanceResult resultForClass(TodayClass c) => _resultOf(
    c.subject,
    except: c.status == ClassStatus.attended ? c.recordId : null,
  );

  void skip(TodayClass c) => mark(c, ClassStatus.skipped);

  void undoSkip(TodayClass c) {
    if (schedule.isHeld(c.slot, _today, _now)) {
      mark(c, ClassStatus.attended);
    } else {
      _focusedSlot = c.slot.id;
      _apply(BookChange(removedRecords: [c.recordId]));
    }
  }

  void mark(TodayClass c, ClassStatus status) {
    _focusedSlot = c.slot.id;
    final record = schedule.recordFor(_book, c.slot, _today, status);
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

  AttendanceResult _resultOf(Subject subject, {String? except}) {
    final hours = schedule.hoursOf(_book, subject, except: except);
    return calculateAttendance(
      attended: hours.attended,
      held: hours.held,
      minimum: minimum,
      hoursPerClass: hours.hoursPerClass,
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
      hours: subject.hoursPerClass,
      status: attended ? ClassStatus.attended : ClassStatus.skipped,
    );
    _apply(BookChange(records: [record]));
  }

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

  // Settings.

  void raiseMinimum() => _setMinimum(minimum + AppConstants.minimumStep);

  void lowerMinimum() => _setMinimum(minimum - AppConstants.minimumStep);

  void _setMinimum(int value) {
    final next = value.clamp(
      AppConstants.minimumLowest,
      AppConstants.minimumHighest,
    );
    if (next != minimum) _change(_settings.copyWith(minimum: next));
  }

  void toggleAskAfterClass() =>
      _change(_settings.copyWith(askAfterClass: !askAfterClass));

  void toggleWarnWhenLow() =>
      _change(_settings.copyWith(warnWhenLow: !warnWhenLow));

  void _change(AppSettings settings) {
    _settings = settings;
    _save(() => _settingsService.save(settings));
    notifyListeners();
  }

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
    _change(
      AppSettings(
        minimum: minimum,
        askAfterClass: askAfterClass,
        warnWhenLow: warnWhenLow,
        introDone: introDone,
        semesterEnds: setup.semesterEnds,
        personName: setup.personName,
        className: setup.className,
      ),
    );
    refresh();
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
