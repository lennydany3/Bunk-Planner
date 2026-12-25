import 'package:bunk_planner/config/sample_data.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/models/timetable_setup.dart';
import 'package:bunk_planner/models/week_class.dart';
import 'package:bunk_planner/providers/attendance_provider.dart';
import 'package:bunk_planner/services/attendance_database.dart';
import 'package:bunk_planner/services/settings_service.dart';
import 'package:bunk_planner/utils/attendance_calculator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/design_week.dart';
import '../support/sqlite_for_tests.dart';

/// The whole path from the provider to a real database and back.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late AttendanceProvider attendance;

  /// Opens the app on whatever is stored.
  Future<void> open() async {
    attendance = AttendanceProvider(
      database: AttendanceDatabase(),
      settingsService: SettingsService(),
      clock: () => now,
      sample: sampleTimetable,
    );
    await attendance.load();
  }

  Future<void> restart() async {
    await attendance.saved;
    attendance.dispose();
    await open();
  }

  void goTo(DateTime moment) {
    now = moment;
    attendance.refresh();
  }

  (int, int) hours(String name) {
    final subject = attendance.subjects.firstWhere((s) => s.name == name);
    final result = attendance.resultFor(subject);
    return (result.attended, result.held);
  }

  // A Tuesday with DBMS 10 to 11, Maths 11 to 12, OS 1 to 2, ML Lab 2 to 4.
  setUp(() async {
    // The app reports a failed save and carries on. Here it fails the test.
    final failedSaves = <Object>[];
    final report = FlutterError.onError;
    FlutterError.onError = (details) => failedSaves.add(details.exception);
    useSystemSqlite();
    addTearDown(() async {
      await attendance.saved;
      FlutterError.onError = report;
      expect(failedSaves, isEmpty);
    });
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 3, 24, 9);
    await open();
    attendance.finishIntro();
  });

  test('skip counts at once, undo takes it back', () async {
    final dbms = attendance.today.first;
    attendance.skip(dbms);
    expect(hours('DBMS'), (39, 50));
    expect(attendance.focused!.isSkipped, true);
    await restart();
    expect(hours('DBMS'), (39, 50));
    attendance.undoMark(attendance.today.first);
    expect(hours('DBMS'), (39, 49));
    await restart();
    expect(hours('DBMS'), (39, 49));
    // It counts as attended once it ends.
    goTo(DateTime(2026, 3, 24, 11));
    expect(hours('DBMS'), (40, 50));
  });

  test('a class counts as attended once it ends, and only once', () async {
    goTo(DateTime(2026, 3, 24, 10, 59));
    expect(hours('DBMS'), (39, 49));
    expect(attendance.nextChange, DateTime(2026, 3, 24, 11));
    goTo(DateTime(2026, 3, 24, 11));
    expect(hours('DBMS'), (40, 50));
    expect(attendance.focused!.subject.name, 'Maths');
    attendance.refresh();
    await restart();
    expect(hours('DBMS'), (40, 50));
  });

  test('skipping after the class ended, then undo', () {
    goTo(DateTime(2026, 3, 24, 12, 30));
    final dbms = attendance.today.first;
    // Same answer as before class: skipping it now has the same effect.
    expect(attendance.resultForClass(dbms).skipsLeft, 3);
    attendance.skip(dbms);
    expect(hours('DBMS'), (39, 50));
    attendance.undoMark(attendance.today.first);
    expect(hours('DBMS'), (40, 50));
  });

  test('a skipped class stays skipped after it ends', () {
    attendance.skip(attendance.today.first);
    goTo(DateTime(2026, 3, 24, 18));
    expect(hours('DBMS'), (39, 50));
    expect(hours('Maths'), (32, 41));
  });

  test('a cancelled class does not count', () async {
    attendance.mark(attendance.today.first, ClassStatus.cancelled);
    goTo(DateTime(2026, 3, 24, 18));
    expect(hours('DBMS'), (39, 49));
    await restart();
    expect(hours('DBMS'), (39, 49));
  });

  test('on duty counts as present and is kept', () async {
    // Counts at once, like a skip does, and only once.
    attendance.mark(attendance.today.first, ClassStatus.onDuty);
    expect(hours('DBMS'), (40, 50));
    goTo(DateTime(2026, 3, 24, 18));
    expect(hours('DBMS'), (40, 50));
    await restart();
    expect(hours('DBMS'), (40, 50));
    expect(attendance.today.first.isOnDuty, true);
    // A skip that turns out to be on duty.
    final maths = attendance.today[1];
    attendance.skip(maths);
    expect(hours('Maths'), (31, 41));
    attendance.mark(maths, ClassStatus.onDuty);
    expect(hours('Maths'), (32, 41));
  });

  test('a day off does not use a skip for a class on duty', () async {
    final wednesday = DateTime.utc(2026, 3, 25);
    attendance
      ..pickOnly({0})
      ..saveDays();
    expect(attendance.comingDays.first, wednesday);
    goTo(DateTime(2026, 3, 25, 7));
    final first = attendance.today.first;
    expect(first.isSkipped, true);
    attendance.mark(first, ClassStatus.onDuty);
    goTo(DateTime(2026, 3, 25, 18));
    expect(attendance.today.first.isOnDuty, true);
  });

  test('a holiday does not count, before and after the fact', () async {
    final wednesday = DateTime.utc(2026, 3, 25);
    attendance.setHoliday(wednesday, isHoliday: true);
    expect(attendance.comingDays, hasLength(2));
    goTo(DateTime(2026, 3, 25, 18));
    expect(attendance.today, isEmpty);
    expect(attendance.focused, null);
    expect(hours('Networks'), (44, 50));
    expect(hours('DBMS'), (40, 50)); // Tuesday only.

    await restart();
    goTo(DateTime(2026, 3, 26, 18));
    expect(hours('Networks'), (45, 51));
    attendance.setHoliday(DateTime.utc(2026, 3, 26), isHoliday: true);
    expect(hours('Networks'), (44, 50));
    attendance.setHoliday(DateTime.utc(2026, 3, 26), isHoliday: false);
    expect(hours('Networks'), (45, 51));
  });

  test('a two hour lab counts two hours', () {
    final lab = attendance.today.last;
    expect(lab.subject.name, 'ML Lab');
    attendance.skip(lab);
    expect(hours('ML Lab'), (30, 38));
    attendance.addClass(lab.subject, attended: true);
    expect(hours('ML Lab'), (32, 40));
  });

  test('joining mid-semester and mid-day', () {
    now = DateTime(2026, 3, 24, 12, 30);
    attendance.replaceTimetable(sampleTimetable(now));
    // DBMS and Maths were over, so the starting numbers include them.
    expect(hours('DBMS'), (39, 49));
    expect(hours('Maths'), (31, 40));
    expect(attendance.focused!.subject.name, 'OS');
    goTo(DateTime(2026, 3, 24, 18));
    expect(hours('DBMS'), (39, 49));
    expect(hours('OS'), (36, 49));
    // A class from before can still be marked, and undo restores it.
    attendance.skip(attendance.today.first);
    expect(hours('DBMS'), (39, 50));
    attendance.undoMark(attendance.today.first);
    expect(hours('DBMS'), (39, 49));
  });

  test('saying went changes no total, is kept, and can be undone', () async {
    expect(attendance.today.first.isAsking, false); // Not over yet.
    goTo(DateTime(2026, 3, 24, 11));
    expect(attendance.today.first.isAsking, true);
    expect(hours('DBMS'), (40, 50));
    final id = attendance.today.first.recordId;
    attendance.setAskAfterClass(true);
    expect(attendance.isStillAsked(id), true);
    attendance.mark(attendance.today.first, ClassStatus.attended);
    expect(attendance.today.first.isWent, true);
    expect(attendance.isStillAsked(id), false);
    expect(hours('DBMS'), (40, 50));
    await restart();
    expect(attendance.today.first.isWent, true);
    attendance.undoMark(attendance.today.first);
    await restart();
    expect(attendance.today.first.isAsking, true);
    expect(hours('DBMS'), (40, 50));
  });

  test('a timetable added on Friday at 10:45', () async {
    now = DateTime(2026, 3, 27, 10, 45);
    attendance.replaceTimetable(designWeek(now));
    goTo(DateTime(2026, 3, 27, 22, 45));
    const fla = 'Formal Language and Automata';
    expect(attendance.today.map((c) => (c.subject.code, c.status)), [
      ('FLA', null),
      ('ML', null),
      ('CN', null),
      ('PE', ClassStatus.attended),
      ('PE', ClassStatus.attended),
      ('DM', ClassStatus.attended),
    ]);
    expect(attendance.today.every((c) => c.isAsking), true);
    expect(hours(fla), (20, 24));
    attendance.mark(attendance.today.first, ClassStatus.attended);
    expect(hours(fla), (21, 25));
    await restart();
    expect(attendance.today.first.isWent, true);
    expect(hours(fla), (21, 25));
    attendance.undoMark(attendance.today.first);
    expect(attendance.today.first.status, null);
    expect(hours(fla), (20, 24));
  });

  test('a subject without any classes yet', () {
    attendance.replaceTimetable(
      const TimetableSetup(
        subjects: [Subject(id: 1, name: 'New')],
        slots: [],
      ),
    );
    final result = attendance.resultFor(attendance.subjects.single);
    expect(result.percentLabel, '-');
    expect(result.skipsLeft, 0);
    expect(attendance.semesterEnds, null);
  });

  test('changing the minimum changes answers and is kept', () async {
    final dbms = attendance.today.first;
    expect(attendance.resultForClass(dbms).skipsLeft, 3);
    attendance.raiseMinimum();
    expect(attendance.resultForClass(dbms).skipsLeft, 0);
    attendance.setAskAfterClass(true);
    expect(attendance.warnWhenLow, false); // Off for new users.
    await restart();
    expect(attendance.minimum, 80);
    expect(attendance.warnWhenLow, false);
    expect(attendance.askAfterClass, true);
    for (var i = 0; i < 20; i++) {
      attendance.raiseMinimum();
    }
    expect(attendance.minimum, 95);
  });

  test('passing midnight', () {
    attendance.focusOn(attendance.today.first);
    goTo(DateTime(2026, 3, 24, 23, 59));
    expect(attendance.nextChange, DateTime(2026, 3, 25));
    goTo(DateTime(2026, 3, 25));
    expect(attendance.weekday, 'Wed');
    expect(attendance.today.map((c) => c.subject.name), [
      'DBMS',
      'Maths',
      'OS',
      'Networks',
    ]);
    expect(attendance.today.any((c) => c.status != null), false);
    expect(attendance.focused!.slot.startMinute, 9 * 60);
    expect(attendance.comingDays, hasLength(2));
    expect(hours('ML Lab'), (32, 38));
  });

  test('days the app was not opened are filled in', () async {
    await attendance.saved;
    attendance.dispose();
    now = DateTime(2026, 3, 31, 8); // A week later.
    await open();
    expect(hours('DBMS'), (43, 53));
    expect(hours('Maths'), (36, 45));
    expect(hours('ML Lab'), (34, 40));
  });

  test('nothing counts after the semester ends', () {
    goTo(DateTime(2026, 6, 1));
    final total = attendance.total;
    expect((total.attended, total.held), (276, 320));
    expect(attendance.today, isEmpty);
    expect(attendance.comingDays, isEmpty);
  });

  group('days off', () {
    test('saved days are skipped when they come, with undo', () async {
      attendance.toggleDay(1); // Thursday
      expect(attendance.daysSaved, false);
      attendance.saveDays();
      expect(attendance.daysSaved, true);
      await restart();
      expect(attendance.pickedDays, {1});
      expect(attendance.daysSaved, true);

      goTo(DateTime(2026, 3, 26, 7));
      expect(attendance.today.every((c) => c.isSkipped), true);
      expect(hours('Networks'), (45, 52));
      attendance.undoMark(attendance.today.first); // Going to DBMS after all.
      await restart();
      expect(attendance.today.first.isSkipped, false);
      goTo(DateTime(2026, 3, 26, 18));
      expect(hours('DBMS'), (42, 52));
      expect(hours('Maths'), (33, 43));
    });

    test('unpicking a saved day gives it up', () async {
      attendance.toggleDay(1);
      attendance.saveDays();
      attendance.toggleDay(1);
      await restart();
      expect(attendance.pickedDays, isEmpty);
      goTo(DateTime(2026, 3, 26, 18));
      expect(hours('Networks'), (46, 52));
    });

    test('a change is not saved until the button', () async {
      attendance.toggleDay(1);
      attendance.saveDays();
      attendance.toggleDay(0);
      expect(attendance.daysSaved, false);
      await restart();
      expect(attendance.pickedDays, {1});
    });

    test('the rest of today counts, whether it is over or not', () {
      attendance.toggleDay(1);
      final before = attendance.daysOff;
      goTo(DateTime(2026, 3, 24, 18));
      final after = attendance.daysOff;
      for (final result in [before, after]) {
        expect(result.outcome, DaysOffOutcome.safe);
        expect(result.lowest!.result.percentLabel, '76.7%');
      }
    });

    test('next week shows once this one has no classes left', () {
      expect(attendance.comingIsNextWeek, false);
      goTo(DateTime(2026, 3, 27, 8)); // Friday, no Saturday classes.
      expect(attendance.comingIsNextWeek, true);
      expect(attendance.comingDays.first, DateTime.utc(2026, 3, 31));
      expect(attendance.comingDays, hasLength(4));
    });
  });

  test('the semester grid', () {
    var grid = attendance.semester;
    expect(grid.scene.total, 320);
    expect(grid.hoursPerSquare, 1);
    attendance.skip(attendance.today.last); // Two hours.
    goTo(DateTime(2026, 3, 24, 18));
    grid = attendance.semester;
    expect(grid.scene.held, 223);
    expect(grid.scene.recorded, [true, true, true, false, false]);
    expect(grid.scene.total, 320);

    // One extra hour no longer fits.
    attendance.addClass(attendance.subjects.first, attended: true);
    grid = attendance.semester;
    expect(grid.hoursPerSquare, 2);
    expect(grid.scene.total, 161);
    expect(grid.scene.held, 114);
  });

  test('undoing a holiday counts the classes that ended meanwhile', () {
    attendance.setHolidayToday(isHoliday: true);
    goTo(DateTime(2026, 3, 24, 18));
    expect(hours('DBMS'), (39, 49));
    attendance.setHolidayToday(isHoliday: false);
    expect(hours('DBMS'), (40, 50));
  });

  group('editing', () {
    Subject named(String name) =>
        attendance.subjects.firstWhere((s) => s.name == name);

    test('new totals keep the records, a new name too', () async {
      goTo(DateTime(2026, 3, 24, 18)); // One more of everything today.
      expect(hours('DBMS'), (40, 50));
      attendance.saveSubject(
        old: named('DBMS'),
        name: 'Databases',
        attended: 45,
        held: 55,
      );
      expect(hours('Databases'), (45, 55));
      expect(attendance.today.first.status, ClassStatus.attended);
      await restart();
      expect(hours('Databases'), (45, 55));
      expect(attendance.today.first.status, ClassStatus.attended);
      expect(attendance.subjects.first.name, 'Databases');
    });

    test('totals below what is recorded only win after a yes', () async {
      goTo(DateTime(2026, 3, 27, 18));
      expect(hours('Maths'), (36, 45));
      bool save({required bool clearHistory}) => attendance.saveSubject(
        old: named('Maths'),
        name: 'Maths',
        attended: 2,
        held: 3,
        clearHistory: clearHistory,
      );
      expect(save(clearHistory: false), false);
      expect(hours('Maths'), (36, 45));
      expect(save(clearHistory: true), true);
      expect(hours('Maths'), (2, 3));
      attendance.refresh(); // Today's classes are not counted again.
      await restart();
      expect(hours('Maths'), (2, 3));
      goTo(DateTime(2026, 3, 31, 18)); // Next Tuesday.
      expect(hours('Maths'), (3, 4));
    });

    /// Saves the week with [old] replaced by [next].
    void change(WeekClass? old, WeekClass? next) =>
        attendance.saveWeek(attendance.savedWeek.replace(old, next));

    WeekClass onTuesday(String name) => attendance.savedWeek.classes.firstWhere(
      (c) => c.weekday == DateTime.tuesday && c.subjectId == named(name).id,
    );

    test('longer classes count from now on', () async {
      goTo(DateTime(2026, 3, 24, 18));
      final week = attendance.savedWeek;
      attendance.saveWeek(
        week.withClasses([
          for (final c in week.classes)
            c.subjectId == named('DBMS').id ? c.copyWith(hours: 2) : c,
        ]),
      );
      expect(hours('DBMS'), (40, 50)); // Today was one hour.
      goTo(DateTime(2026, 3, 25, 18));
      expect(hours('DBMS'), (42, 52));
      await restart();
      expect(hours('DBMS'), (42, 52));
    });

    test('Today uses the hours of the class, Subjects the shortest', () {
      attendance.saveSubject(
        old: named('DBMS'),
        name: 'DBMS',
        attended: 20,
        held: 24,
      );
      final dbms = onTuesday('DBMS');
      change(dbms, dbms.copyWith(hours: 2));
      final today = attendance.today.first;
      expect(attendance.resultForClass(today).skipsLeft, 1);
      expect(attendance.resultFor(named('DBMS')).skipsLeft, 2);
      attendance.skip(today);
      expect(hours('DBMS'), (20, 26));
    });

    test('a week that did not change keeps every id', () {
      attendance.skip(attendance.today.first);
      final before = attendance.today.map((c) => c.recordId).toList();
      final week = attendance.savedWeek;
      attendance.saveWeek(week.withClasses(week.classes.reversed.toList()));
      expect(attendance.today.map((c) => c.recordId), before);
      expect(attendance.today.first.isSkipped, true);
    });

    test('moving a class of today counts it once', () async {
      WeekClass later(WeekClass c, int minutes) => c.copyWith(
        startMinute: c.startMinute + minutes,
        endMinute: c.endMinute + minutes,
      );
      // Over, and then moved to end later: 10:00 to 11:00.
      goTo(DateTime(2026, 3, 24, 11, 5));
      expect(hours('DBMS'), (40, 50));
      final dbms = onTuesday('DBMS');
      change(dbms, later(dbms, -30));
      expect(hours('DBMS'), (40, 50));
      final again = onTuesday('DBMS');
      attendance.saveWeek(
        attendance.savedWeek.withClasses([
          for (final c in attendance.savedWeek.classes)
            if (c != again && c != onTuesday('Maths')) c,
          later(again, 60),
        ]),
      );
      goTo(DateTime(2026, 3, 24, 18));
      expect(hours('DBMS'), (40, 50));
      await restart();
      expect(hours('DBMS'), (40, 50));
      goTo(DateTime(2026, 3, 31, 18)); // Counts again next week.
      expect(hours('DBMS'), (44, 54));
    });

    test('a class moved to before now still counts today', () {
      goTo(DateTime(2026, 3, 24, 13, 55)); // OS ends at 2:00.
      expect(hours('OS'), (35, 48));
      final os = onTuesday('OS');
      change(os, os.copyWith(endMinute: 13 * 60 + 50));
      expect(hours('OS'), (36, 49));
    });

    test('a skip marked ahead moves along with its class', () {
      attendance.skip(attendance.today.first);
      final dbms = onTuesday('DBMS');
      change(dbms, dbms.copyWith(endMinute: dbms.endMinute - 5));
      expect(attendance.today.first.isSkipped, true);
      expect(hours('DBMS'), (39, 50));
    });

    test('a removed subject takes its classes along', () async {
      attendance.skip(attendance.today.first);
      attendance.removeSubject(named('DBMS'));
      expect(attendance.today, hasLength(3));
      await restart();
      expect(attendance.subjects, hasLength(4));
      expect(attendance.today, hasLength(3));
      expect(attendance.total.held, 174);
    });

    test('moving or removing a class leaves the past alone', () async {
      goTo(DateTime(2026, 3, 24, 18));
      final dbms = onTuesday('DBMS');
      change(
        dbms,
        WeekClass(
          subjectId: dbms.subjectId,
          weekday: DateTime.monday,
          startMinute: 600,
          endMinute: 660,
          hours: 1,
        ),
      );
      expect(hours('DBMS'), (40, 50));
      await restart();
      expect(hours('DBMS'), (40, 50));
      expect(attendance.today, hasLength(3));
      change(onTuesday('Maths'), null);
      expect(hours('Maths'), (32, 41));
      goTo(DateTime(2026, 3, 30, 18)); // Monday.
      expect(hours('DBMS'), (44, 54)); // Tue, Wed, Thu, Fri, Mon.
    });

    test('removing a class skipped ahead of time takes the skip back', () {
      attendance.skip(attendance.today.first);
      change(onTuesday('DBMS'), null);
      expect(hours('DBMS'), (39, 49));
    });

    test('a class added during the day counts once it ends', () {
      goTo(DateTime(2026, 3, 24, 16, 30));
      for (final hour in [15, 16]) {
        // The first one is already over.
        change(
          null,
          WeekClass(
            subjectId: named('Networks').id,
            weekday: DateTime.tuesday,
            startMinute: hour * 60,
            endMinute: hour * 60 + 60,
            hours: 1,
          ),
        );
      }
      goTo(DateTime(2026, 3, 24, 18));
      expect(hours('Networks'), (45, 51));
    });

    test('new subjects and periods are saved with the week', () async {
      final week = attendance.savedWeek
          .withSubject(const Subject(id: -1, name: 'Art', code: 'os'))
          .withSaturday();
      attendance.saveWeek(week.tap(DateTime.saturday, 0, -1));
      await restart();
      final art = named('Art');
      expect(art.id, 6);
      expect(art.code, 'os2'); // OS is taken.
      expect(hours('Art'), (0, 0));
      expect(attendance.classesPerWeek(art), 1);
      expect(attendance.savedWeek.showSaturday, true);
      expect(attendance.savedWeek.periods, week.periods);
      expect(attendance.classesPerWeek(named('DBMS')), 4);
    });

    test('undo last only takes back what was added today', () async {
      final dbms = attendance.subjects.first;
      attendance.addClass(dbms, attended: false);
      attendance.addClass(dbms, attended: true);
      await restart();
      attendance.undoAdded(attendance.subjects.first);
      expect(hours('DBMS'), (39, 50));
      goTo(DateTime(2026, 3, 25, 8));
      expect(attendance.canUndoAdded(attendance.subjects.first), false);
    });
  });

  test('delete data really deletes everything', () async {
    attendance
      ..skip(attendance.today.first)
      ..raiseMinimum()
      ..toggleDay(1)
      ..saveDays()
      ..deleteEverything();
    expect(attendance.subjects, isEmpty);
    await restart();
    expect(attendance.introDone, false);
    expect(attendance.minimum, 75);
    expect(attendance.personName, '');
    expect(attendance.subjects, isEmpty);
    expect(attendance.pickedDays, isEmpty);
    expect(attendance.semesterEnds, null);
  });

  test('without sample data the app starts empty', () async {
    attendance.deleteEverything();
    await attendance.saved;
    attendance.dispose();
    attendance = AttendanceProvider(
      database: AttendanceDatabase(),
      settingsService: SettingsService(),
      clock: () => now,
    );
    await attendance.load();
    attendance.finishIntro();
    expect(attendance.subjects, isEmpty);
    expect(attendance.introDone, true);
  });
}
