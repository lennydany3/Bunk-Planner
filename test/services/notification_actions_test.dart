import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/class_slot.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/providers/attendance_provider.dart';
import 'package:bunk_planner/services/app_link.dart';
import 'package:bunk_planner/services/attendance_database.dart';
import 'package:bunk_planner/services/notification_actions.dart';
import 'package:bunk_planner/services/settings_service.dart';
import 'package:bunk_planner/utils/class_schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/sqlite_for_tests.dart';

/// The buttons on a question, next to an app with its own connection.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final monday = DateTime(2026, 3, 23);
  const id = '2026-03-23/1';
  late DateTime now;
  late AttendanceProvider app;

  // CN from 9 to 10 on Mondays, with 20 of 24 hours before that.
  setUp(() async {
    useSystemSqlite();
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 3, 23, 8);
    await SettingsService().save(const AppSettings(warnWhenLow: true));
    final database = AttendanceDatabase();
    await database.saveTimetable(
      const [
        Subject(
          id: 1,
          name: 'Networks',
          code: 'CN',
          startAttended: 20,
          startHeld: 24,
        ),
      ],
      [
        ClassSlot(
          id: 1,
          subjectId: 1,
          weekday: 1,
          startMinute: 540,
          endMinute: 600,
          addedAt: monday,
        ),
      ],
    );
    app = AttendanceProvider(
      database: database,
      settingsService: SettingsService(),
      clock: () => now,
    );
    await app.load();
    now = DateTime(2026, 3, 23, 10, 2);
  });
  tearDown(() async {
    await app.saved;
    app.dispose();
  });

  Future<({int subjectId, String title, String text})?> press(
    ClassStatus status, {
    String recordId = id,
  }) => answerQuestion(
    recordId,
    status,
    database: AttendanceDatabase(isShared: false),
    settings: SettingsService(),
    now: now,
  );

  (int, int) total() {
    final result = app.resultFor(app.subjects.single);
    return (result.attended, result.held);
  }

  test('skipped with the app closed', () async {
    final low = await press(ClassStatus.skipped);
    expect(low?.title, 'One skip left in CN');
    await app.reload();
    expect(total(), (20, 25));
    // Pressed again: the same record, and no second warning.
    expect(await press(ClassStatus.skipped), null);
    await app.reload();
    expect(total(), (20, 25));
  });

  test('went and cancelled', () async {
    expect(await press(ClassStatus.attended), null);
    await app.reload();
    expect(total(), (21, 25));
    // The app knows it was answered, and does not ask again.
    expect(app.today.single.isWent, true);
    expect(await press(ClassStatus.cancelled), null);
    await app.reload();
    expect(total(), (20, 24));
  });

  test('no warning while the switch is off', () async {
    app.setWarnWhenLow(false);
    await app.saved;
    expect(await press(ClassStatus.skipped), null);
  });

  test('a deleted class or a holiday changes nothing', () async {
    await press(ClassStatus.skipped, recordId: '2026-03-23/7');
    await press(ClassStatus.skipped, recordId: '2026-03-24/1'); // A Tuesday.
    app.setHoliday(DateTime.utc(2026, 3, 23), isHoliday: true);
    await app.saved;
    await press(ClassStatus.skipped);
    await app.reload();
    expect(total(), (20, 24));
  });

  test('an answer is not lost when the app catches up later', () async {
    await press(ClassStatus.skipped);
    app.refresh(); // Does not know about the answer yet.
    expect(total(), (21, 25));
    await app.reload();
    expect(total(), (20, 25));
  });

  test('a change in the app during a reload is kept', () async {
    app.refresh();
    final reload = app.reload();
    app.addClass(app.subjects.single, attended: false);
    await press(ClassStatus.skipped);
    await reload;
    await app.reload();
    expect(total(), (20, 26));
  });

  test('both at the same moment', () async {
    app.addClass(app.subjects.single, attended: true);
    await Future.wait([
      press(ClassStatus.skipped),
      app.saved,
      press(ClassStatus.skipped),
    ]);
    await app.reload();
    expect(total(), (21, 26));
  });

  test('a caught up record never replaces a chosen one', () async {
    final database = AttendanceDatabase();
    final slot = (await database.load()).slots.single;
    ClassRecord record(ClassStatus status) =>
        recordFor(slot, DateTime.utc(2026, 3, 23), status);
    final skipped = BookChange(records: [record(ClassStatus.skipped)]);
    final caughtUp = BookChange(caughtUp: [record(ClassStatus.attended)]);
    await database.apply(skipped);
    await database.apply(caughtUp);
    expect((await database.load()).records[id]!.status, ClassStatus.skipped);
    final book = AttendanceBook()
      ..apply(skipped)
      ..apply(caughtUp);
    expect(book.records[id]!.status, ClassStatus.skipped);
  });

  test('the app hears about changes, and tells when it is on screen', () async {
    var changes = 0;
    AppLink.tellApp(); // Nobody listens. That is fine.
    AppLink.listen(() => changes++);
    expect(AppLink.isOnScreen, false);
    AppLink.isOnScreen = true;
    expect(AppLink.isOnScreen, true);
    AppLink.tellApp();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(changes, 1);
    AppLink.stop();
    expect(AppLink.isOnScreen, false);
  });
}
