import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_slot.dart';
import 'package:bunk_planner/models/period.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/models/timetable_setup.dart';
import 'package:bunk_planner/services/attendance_database.dart';
import 'package:bunk_planner/services/draft_service.dart';
import 'package:bunk_planner/services/notification_service.dart';
import 'package:bunk_planner/services/settings_service.dart';
import 'package:bunk_planner/utils/notification_plan.dart';

/// Keeps everything in memory. The real ones have their own tests.
class FakeDrafts implements DraftService {
  String? text;

  @override
  Future<String?> load() async => text;

  @override
  Future<void> save(String? draft) async => text = draft;
}

class FakeNotifications implements NotificationService {
  FakeNotifications({this.isOn = true, this.answer = true});

  /// Whether Android allows notifications, and what it says when asked.
  bool isOn;
  bool answer;
  int timesAsked = 0;

  /// Until the question of Android is answered. Null for at once.
  Future<void>? wait;
  List<Question> planned = [];
  void Function(String recordId)? onOpen;
  bool Function(String recordId)? isAsked;

  @override
  Future<void> start(void Function(String recordId) onOpen) async =>
      this.onOpen = onOpen;

  @override
  Future<bool> isAllowed() async => isOn;

  @override
  Future<bool> askPermission() async {
    timesAsked++;
    await wait;
    return isOn = answer;
  }

  @override
  Future<void> plan(List<Question> questions) async => planned = questions;

  @override
  Future<void> cancelOthers(
    List<Question> planned,
    bool Function(String recordId) isAsked,
  ) async => this.isAsked = isAsked;

  @override
  Future<void> warn(int subjectId, String title, String text) async {}

  @override
  Future<void> cancelAll() async => planned = [];
}

class FakeDatabase implements AttendanceDatabase {
  FakeDatabase([TimetableSetup? setup, List<Period> periods = const []])
    : _book = AttendanceBook(
        subjects: setup?.subjects ?? const [],
        slots: setup?.slots ?? const [],
        periods: periods,
      );

  AttendanceBook _book;

  @override
  Future<AttendanceBook> load() async => AttendanceBook(
    subjects: _book.subjects,
    slots: _book.slots,
    periods: _book.periods,
    records: {..._book.records},
    dayMarks: {..._book.dayMarks},
  );

  @override
  Future<void> saveTimetable(List<Subject> subjects, List<ClassSlot> slots) =>
      Future.sync(
        () => _book = AttendanceBook(subjects: subjects, slots: slots),
      );

  @override
  Future<void> replaceAll(AttendanceBook book) async => _book = AttendanceBook(
    subjects: book.subjects,
    slots: book.slots,
    periods: book.periods,
    records: {...book.records},
    dayMarks: {...book.dayMarks},
  );

  @override
  Future<void> apply(BookChange change) async => _book.apply(change);

  @override
  Future<void> change(BookChange Function(AttendanceBook book) decide) async =>
      _book.apply(decide(await load()));

  @override
  Future<void> deleteEverything() async => _book = AttendanceBook();

  @override
  Future<void> close() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeSettings implements SettingsService {
  FakeSettings([this._settings = const AppSettings()]);

  AppSettings _settings;

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async => _settings = settings;

  DateTime? changedAt;

  @override
  Future<DateTime?> lastChange() async => changedAt;

  @override
  Future<void> saveLastChange(DateTime time) async => changedAt = time;

  @override
  Future<void> deleteEverything() async {
    _settings = const AppSettings();
    changedAt = null;
  }
}
