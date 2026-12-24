import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_slot.dart';
import 'package:bunk_planner/models/period.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/models/timetable_setup.dart';
import 'package:bunk_planner/services/attendance_database.dart';
import 'package:bunk_planner/services/draft_service.dart';
import 'package:bunk_planner/services/settings_service.dart';

/// Keeps everything in memory. The real ones have their own tests.
class FakeDrafts implements DraftService {
  String? text;

  @override
  Future<String?> load() async => text;

  @override
  Future<void> save(String? draft) async => text = draft;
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
  Future<void> apply(BookChange change) async => _book.apply(change);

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

  @override
  Future<void> deleteEverything() async => _settings = const AppSettings();
}
