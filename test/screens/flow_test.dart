import 'dart:async';

import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/config/feature_flags.dart';
import 'package:bunk_planner/widgets/dot_picture.dart';
import 'package:bunk_planner/widgets/stepper_row.dart';
import 'package:bunk_planner/widgets/text_row.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import 'harness.dart';

void main() {
  void sees(String text) => expect(find.text(text), findsOneWidget);

  testWidgets('the whole intro, with animations, keeps one picture', (
    tester,
  ) async {
    await startApp(tester, hasBackup: false, still: false);
    final picture = tester.state(find.byType(DotPicture));
    void samePicture() =>
        expect(tester.state(find.byType(DotPicture)), same(picture));

    sees('Can you skip it?');
    await slide(tester, 'Slide to continue');
    sees('Skipped too much?');
    await slide(tester, 'Slide to continue');
    sees('Going home?');
    await slide(tester, 'Slide to start');
    sees('Want a nudge?');
    samePicture();
    await tapText(tester, 'Not now');
    await run(tester, 400);
    sees('Save your skips,');
    samePicture();
    await tapText(tester, 'Continue with Google');
    expect(find.textContaining('Backup is coming later.'), findsOneWidget);
    await tapText(tester, 'Continue without account');
    await run(tester, 400);
    samePicture();
    await tapText(tester, '+');
    await tapText(tester, 'Continue');
    await run(tester, 400);
    samePicture();
    await tapText(tester, 'Type it in myself');
    sees('When do classes run?');
  });

  testWidgets('text and picture break up together', (tester) async {
    await startApp(tester, still: false);
    for (final (from, to, label) in [
      ('Can you skip it?', 'Skipped too much?', 'Slide to continue'),
      ('Skipped too much?', 'Going home?', 'Slide to continue'),
      ('Going home?', 'Want a nudge?', 'Slide to start'),
    ]) {
      await tester.drag(find.bySemanticsLabel(label), const Offset(400, 0));
      for (var i = 0; i < 100 && find.text(to).evaluate().isEmpty; i++) {
        await run(tester, 20);
      }
      await run(tester, 340);
      // Half way: both pages are there, in place, with one picture.
      expect(tester.getTopLeft(find.text(from)).dx, 20);
      expect(tester.getTopLeft(find.text(to)).dx, 20);
      expect(find.byType(DotPicture), findsOneWidget);
      expect(tester.getTopLeft(find.byType(DotPicture)).dx, 0);
      await run(tester, 700);
      expect(find.text(from), findsNothing);
      expect(tester.getTopLeft(find.text(to)).dx, 20);
    }
  });

  testWidgets('skip intro, then the back button', (tester) async {
    await startApp(tester);
    await tapText(tester, 'Skip intro');
    sees('Want a nudge?');
    await tapText(tester, 'Not now');
    sees('Save your skips,');
    await tester.binding.handlePopRoute();
    await run(tester, 100);
    sees('Want a nudge?');
    await tester.binding.handlePopRoute();
    await run(tester, 100);
    sees('Going home?');
  });

  for (final (button, answer, timesAsked) in [
    ('Allow notifications', true, 1),
    ('Allow notifications', false, 1),
    ('Not now', true, 0),
  ]) {
    testWidgets('$button in the intro, Android says $answer', (tester) async {
      final notifications = FakeNotifications(isOn: false, answer: answer);
      final attendance = await startApp(
        tester,
        empty: true,
        notifications: notifications,
      );
      await tapText(tester, 'Skip intro');
      expect(notifications.timesAsked, 0); // Only after a tap.
      await tapText(tester, button);
      sees('Save your skips,');
      expect(notifications.timesAsked, timesAsked);
      final isOn = timesAsked == 1 && answer;
      expect(attendance.askAfterClass, isOn);
      expect(attendance.warnWhenLow, isOn);
    });
  }

  testWidgets('tapping on while Android asks goes one page further', (
    tester,
  ) async {
    final answered = Completer<void>();
    final notifications = FakeNotifications(isOn: false)
      ..wait = answered.future;
    final attendance = await startApp(
      tester,
      empty: true,
      notifications: notifications,
    );
    await tapText(tester, 'Skip intro');
    await tapText(tester, 'Allow notifications');
    await tapText(tester, 'Allow notifications');
    await tapText(tester, 'Not now');
    sees('Want a nudge?');
    answered.complete();
    await run(tester, 200);
    sees('Save your skips,');
    expect(notifications.timesAsked, 1);
    expect(attendance.askAfterClass, true);
  });

  testWidgets('skip and undo on Today', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    sees('Skip DBMS today,');
    sees('3 skips left.');
    await slide(tester, 'Slide to skip');
    sees('Skipped DBMS,');
    sees('2 skips left.');
    sees('skipped');
    await tapText(tester, 'Undo');
    sees('Skip DBMS today,');

    await tapText(tester, 'Maths');
    await slide(tester, 'Slide to skip');
    sees('0 skips left.');
    await tapText(tester, 'OS');
    sees('attend 4 first.');
    await slide(tester, 'Slide to skip anyway');
    sees('Skipped OS,');
    sees('attend the next 7.');
  });

  testWidgets('today says what a skip does to the percentage', (tester) async {
    var now = designDay;
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      clock: () => now,
    );
    sees('79.6% now, 78.0% if you skip.');
    await tapText(tester, 'OS');
    sees('72.9% now, 71.4% if you skip.');
    await tapText(tester, 'ML Lab'); // Two hours.
    sees('83.3% now, 78.9% if you skip.');
    await tapText(tester, 'DBMS');
    await slide(tester, 'Slide to skip');
    sees('78.0% now.'); // As promised.
    await tapText(tester, 'Undo');
    sees('79.6% now, 78.0% if you skip.');

    // Over: it counts as attended until the answer, 40 of 50.
    now = DateTime(2026, 3, 24, 11, 30);
    attendance.refresh();
    await run(tester, 100);
    await tapText(tester, 'DBMS');
    sees('80.0% now.');
  });

  testWidgets('days off', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    final picture = tester.state(find.byType(DotPicture).hitTestable());
    await tapText(tester, 'Days off');
    // Today's picture carries over, so it can break up into this one.
    expect(tester.state(find.byType(DotPicture).hitTestable()), same(picture));
    sees('Pick your days,');
    await tapText(tester, 'Friday');
    sees('only just safe.');
    await tapText(tester, 'Thursday');
    sees('Not Thu and Fri,');
    sees('Uses 3 Maths, 2 DBMS, 1 ML Lab, 1 Networks');
    await tapText(tester, 'Take Thu only');
    sees('Take Thu off,');
    await tapText(tester, 'Save days off');
    sees('Saved');
    await tapText(tester, 'Wednesday');
    await tapText(tester, 'Friday');
    sees('Not Wed to Fri,');
    sees('Maths hits 71.1%.');
    sees('Below 75%: Maths, OS');
    await tapText(tester, 'Thursday');
    await tapText(tester, 'Friday');
    sees('Not Wed,');
    expect(find.textContaining('only'), findsNothing);
  });

  testWidgets('subjects open one at a time and keep their state', (
    tester,
  ) async {
    await startApp(tester, route: AppRoutes.home);
    await tapText(tester, 'Subjects');
    sees('39 of 49 attended');
    await tapText(tester, '+1 missed');
    sees('39 of 50 attended');
    final number = tester.state(find.byType(DotPicture).hitTestable());
    await tapText(tester, 'ML Lab');
    expect(find.text('39 of 50 attended'), findsNothing);
    expect(tester.state(find.byType(DotPicture).hitTestable()), same(number));
    await tapText(tester, '+1 attended');
    sees('32 of 38 attended'); // A lab class is 2 hours.
    await tapText(tester, 'Profile');
    sees('181 hours in,');
    await tapText(tester, 'Subjects');
    sees('32 of 38 attended');
  });

  testWidgets('profile changes every answer', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    await tapText(tester, 'Profile');
    sees('179 hours in,');
    sees('44 missed.');
    sees('80.3%');
    await tapText(tester, '+');
    sees('80%');
    await tapText(tester, 'Warn when low');
    sees('Off');
    await tapText(tester, 'Today');
    sees('Go to DBMS today,');
  });

  testWidgets('share goes back to where it was opened', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    await tapText(tester, 'Subjects');
    await tapText(tester, 'Share timetable');
    await tapText(tester, '< Subjects');
    sees('Skips left');
    await tapText(tester, 'Profile');
    await tapText(tester, 'More');
    await tapText(tester, 'Share timetable');
    await tapText(tester, '< Profile');
    sees('The small stuff,');
  });

  testWidgets('delete needs two taps and starts over', (tester) async {
    final attendance = await startApp(tester, route: AppRoutes.home);
    attendance
      ..raiseMinimum()
      ..skip(attendance.today.first);
    await run(tester, 50);
    await tapText(tester, 'Profile');
    await tapText(tester, 'More');
    await tapText(tester, 'Delete data');
    sees('Tap to confirm');
    await tapText(tester, '< Profile');
    await tapText(tester, 'More');
    await tapText(tester, 'Delete data'); // It was reset.
    await tapText(tester, 'Tap to confirm');
    sees('Can you skip it?');
    expect(attendance.minimum, 75);
    expect(attendance.subjects, isEmpty);
  });

  testWidgets('screen readers get the answer and the rows', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    expect(
      find.bySemanticsLabel('Skip DBMS today, 3 skips left.'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('10:00, DBMS, 3 left')),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    expect(find.bySemanticsLabel('A scooter on an open road'), findsOneWidget);
  });

  Future<void> type(WidgetTester tester, String row, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.ancestor(of: find.text(row), matching: find.byType(TextRow)),
        matching: find.byType(EditableText),
      ),
      text,
    );
    await run(tester, 60);
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await run(tester, 100);
  }

  testWidgets('typing in a timetable from the intro to Today', (tester) async {
    final attendance = await startApp(tester, empty: true);
    await tapText(tester, 'Skip intro');
    await tapText(tester, 'Allow notifications');
    await tapText(tester, 'Continue without account');
    await tapText(tester, 'Continue');
    await tapText(tester, 'Type it in myself');

    sees('8:00 am');
    await tapLabel(tester, 'Each class, more');
    sees('55 min');
    await tapLabel(tester, 'Each class, less');
    await tapText(tester, 'Save');

    sees('Done, 0 classes');
    await tapLabel(tester, 'Tuesday, 9:40 to 10:30, empty'); // No subject yet.
    sees('New subject,');
    await tapText(tester, 'Add');
    sees('Give it a name.');
    await type(tester, 'Name', ' Computer Networks ');
    sees('CN');
    await tapText(tester, 'Add');
    await tapLabel(tester, 'Tuesday, 9:40 to 10:30, empty');
    sees('Done, 1 class');
    await tapLabel(tester, 'Tuesday, 9:40 to 10:30, CN');
    sees('Done, 0 classes');
    await tapText(tester, 'Undo');
    sees('Done, 1 class');

    await tapText(tester, '+ New');
    await type(tester, 'Name', 'computer networks');
    await tapText(tester, 'Add');
    sees('You already have that one.');
    await type(tester, 'Name', 'Machine Learning');
    await type(tester, 'Short name', 'cn');
    await tapText(tester, 'Add');
    sees('That short name is taken.');
    await type(tester, 'Short name', 'ML');
    await tapText(tester, 'Add');

    // A lab over two periods, and not across lunch.
    final cell = tester.getCenter(
      find.bySemanticsLabel('Tuesday, 10:50 to 11:40, empty'),
    );
    final hold = await tester.startGesture(cell);
    await run(tester, 700);
    await hold.moveBy(const Offset(0, 40));
    await hold.moveBy(const Offset(0, 80));
    await run(tester, 40);
    await hold.up();
    await run(tester, 60);
    expect(
      find.bySemanticsLabel('Tuesday, 10:50 to 12:30, ML'),
      findsOneWidget,
    );
    sees('Done, 2 classes');
    await tapText(tester, 'Done, 2 classes');

    sees('What do you take?');
    expect(find.text('add hours'), findsNWidgets(2));
    await tapText(tester, 'Computer Networks');
    await type(tester, 'Hours attended', '50');
    await type(tester, 'Hours held', '24');
    sees("You can't attend more than were held.");
    await tapText(tester, 'Save');
    sees('Hours held'); // Still here.
    await type(tester, 'Hours attended', '20');
    sees('83.3%, 2 left');
    await tapText(tester, 'Save');
    await tapText(tester, 'Machine Learning');
    await type(tester, 'Hours attended', '20');
    await type(tester, 'Hours held', '24');
    sees('83.3%, 1 left'); // It only has a two hour lab.
    await tapText(tester, 'Save');
    expect(find.text('20 of 24'), findsNWidgets(2));

    await tapText(tester, 'Continue');
    await type(tester, 'Name', 'Asha');
    sees('not set');
    await tapText(tester, 'Semester ends');
    sees('July 2026');
    await tapText(tester, '30');
    sees('Thu 30 Jul');
    await tapText(tester, 'Done');

    sees('Skip CN today,');
    sees('2 skips left.');
    sees('Machine Learning');
    sees('last one');
    expect(attendance.introDone, true);
    expect(attendance.personName, 'Asha');
    expect(attendance.askAfterClass, true); // Kept through the setup.
    expect(attendance.semesterEnds, DateTime.utc(2026, 7, 30));
  });

  testWidgets('holding a stepper keeps it going', (tester) async {
    await startApp(tester, route: AppRoutes.classTimes);
    final more = find.bySemanticsLabel(RegExp(', more\$')).first;
    final row = find.ancestor(of: more, matching: find.byType(StepperRow));
    String value() => tester.widget<StepperRow>(row).value;
    final start = value();
    final hold = await tester.startGesture(tester.getCenter(more));
    await run(tester, 700);
    final during = value();
    expect(during, isNot(start));
    await run(tester, 200);
    expect(value(), isNot(during));
    await hold.up();
    await run(tester, 60);
    final end = value();
    await run(tester, 500);
    expect(value(), end);
  });

  test('a plain build can read photos', () {
    expect(FeatureFlags.timetablePhoto, true);
  });

  testWidgets('says so when photo reading is off', (tester) async {
    await startApp(tester, route: AppRoutes.home, empty: true);
    await tapText(tester, 'Add classes');
    await tapText(tester, 'Upload timetable photo');
    sees('Photo reading is off right now. Type it in for now.');
    await tapText(tester, 'Type it in myself');
    sees('When do classes run?');
  });

  testWidgets('picking the last day of the semester', (tester) async {
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      introDone: true,
    );
    Future<void> open() async {
      await tapText(tester, 'Profile');
      await tapText(tester, 'More');
      await tapText(tester, 'Semester ends');
      await tapText(tester, 'Semester ends');
    }

    await open();
    sees('Thu 30 Apr');
    sees('April 2026');
    await tester.tap(find.bySemanticsLabel('Month after'));
    await run(tester, 60);
    sees('May 2026');
    sees('Thu 30 Apr'); // Looking around changes nothing.
    await tester.tap(find.bySemanticsLabel('Friday 15 May 2026'));
    await run(tester, 60);
    sees('Fri 15 May');
    expect(find.text('May 2026'), findsNothing); // Closed again.
    await tapText(tester, 'Save');
    expect(attendance.semesterEnds, DateTime.utc(2026, 5, 15));

    await tapText(tester, 'Semester ends');
    await tapText(tester, 'Semester ends');
    await tapText(tester, 'Not sure yet');
    sees('not set');
    await tapText(tester, 'Save');
    expect(attendance.semesterEnds, null);
  });

  testWidgets('editing and removing from Profile', (tester) async {
    await startApp(tester, route: AppRoutes.home, introDone: true);
    await tapText(tester, 'Profile');
    await tapText(tester, 'Edit subjects');
    await tapText(tester, 'OS');
    sees('72.9%, attend 4');
    await tapText(tester, 'Remove');
    await tapText(tester, 'Tap to confirm');
    expect(find.text('OS'), findsNothing);
    await tapText(tester, 'Timetable');
    await tester.longPress(
      find.bySemanticsLabel('Tuesday, 11:00 to 12:00, Maths'),
    );
    await run(tester, 100);
    sees('Tue at 11:00.');
    await tapText(tester, 'Remove');
    await tapText(tester, 'Tap to confirm');
    await tapText(tester, 'Done, 12 classes');
    sees('4'); // Subjects on the Profile tile.
    await tapText(tester, 'Today');
    expect(find.text('Maths'), findsNothing);
    expect(find.text('OS'), findsNothing);
  });

  testWidgets('a cancelled class and a holiday, with undo', (tester) async {
    final attendance = await startApp(tester, route: AppRoutes.home);
    await mark(tester, 'Class cancelled', 'Slide to mark cancelled');
    sees('DBMS is cancelled,');
    sees('cancelled');
    expect(find.text('Class cancelled'), findsNothing);
    await tapText(tester, 'Undo');
    sees('Skip DBMS today,');
    await mark(tester, 'Holiday today', 'Slide to mark holiday');
    sees("It's a holiday,");
    sees('nothing counts.');
    expect(attendance.isHolidayToday, true);
    await tapText(tester, 'Undo');
    sees('Skip DBMS today,');
  });

  testWidgets('on duty, with undo', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    await mark(tester, 'On duty', 'Slide to mark on duty');
    sees('On duty for DBMS,');
    sees('counts as present.');
    sees('on duty');
    expect(find.text('On duty'), findsNothing);
    await tapText(tester, 'Undo');
    sees('Skip DBMS today,');
    // Also for a class that was marked as skipped before.
    await slide(tester, 'Slide to skip');
    await mark(tester, 'On duty', 'Slide to mark on duty');
    sees('On duty for DBMS,');
    await tapText(tester, 'Subjects');
    sees('40 of 50 attended');
  });

  testWidgets('a class that is over asks whether you went', (tester) async {
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      withDesignWeek: true,
      clock: () => DateTime(2026, 3, 24, 18),
    );
    sees('Did you go to PE?');
    sees('Counted as went.');
    expect(find.text('went?'), findsNWidgets(4));
    // Picking alone saves nothing. It can be let go of, or changed.
    await tapText(tester, 'Went');
    expect(find.bySemanticsLabel('Slide to mark went'), findsOneWidget);
    sees('Did you go to PE?');
    expect(attendance.today.last.isAsking, true);
    await tapText(tester, 'Went');
    expect(find.bySemanticsLabel('Slide to mark went'), findsNothing);
    await tapText(tester, 'Skipped');
    expect(find.bySemanticsLabel('Slide to skip'), findsOneWidget);
    expect(attendance.today.last.isAsking, true);
    await tapText(tester, 'Went');
    await slide(tester, 'Slide to mark went');
    sees('Went to PE,');
    sees("it's counted.");
    sees('went');
    await tapText(tester, 'Undo');
    await mark(tester, 'Skipped', 'Slide to skip');
    sees('Skipped PE,');
    expect(attendance.today.last.isSkipped, true);
    // Over before the timetable was added.
    await tapText(tester, 'Wearable Technology');
    sees('Did you go to OE?');
    sees('Not counted yet.');
    sees('not counted');
    await mark(tester, 'Class cancelled', 'Slide to mark cancelled');
    sees('OE is cancelled,');
  });

  testWidgets('a choice does nothing until the slide', (tester) async {
    final attendance = await startApp(tester, route: AppRoutes.home);
    Finder bar(String label) => find.bySemanticsLabel(label);
    await tapText(tester, 'On duty');
    sees('Skip DBMS today,');
    expect(attendance.today.first.status, null);
    expect(bar('Slide to mark on duty'), findsOneWidget);
    await tapText(tester, 'Holiday today'); // Only one at a time.
    expect(bar('Slide to mark holiday'), findsOneWidget);
    await tapText(tester, 'Holiday today'); // Again lets go of it.
    expect(bar('Slide to skip'), findsOneWidget);

    // It is not carried over to another class or another visit.
    await tapText(tester, 'On duty');
    await tapText(tester, 'Maths');
    expect(bar('Slide to skip'), findsOneWidget);
    await tapText(tester, 'On duty');
    await tapText(tester, 'Subjects');
    await tapText(tester, 'Today');
    expect(bar('Slide to skip'), findsOneWidget);

    // A marked class shows Undo, until something else is picked.
    await slide(tester, 'Slide to skip');
    sees('Undo');
    await tapText(tester, 'Class cancelled');
    expect(find.text('Undo'), findsNothing);
    await tapText(tester, 'Class cancelled');
    sees('Undo');
    expect(attendance.today[1].isSkipped, true);
  });

  testWidgets('undo last', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    await tapText(tester, 'Subjects');
    expect(find.text('Undo last'), findsNothing);
    await tapText(tester, '+1 missed');
    await tapText(tester, '+1 attended');
    sees('40 of 51 attended');
    await tapText(tester, 'Undo last');
    sees('39 of 50 attended');
    await tapText(tester, 'Undo last');
    sees('39 of 49 attended');
    expect(find.text('Undo last'), findsNothing);
  });

  testWidgets('without subjects every tab says what to do', (tester) async {
    await startApp(tester, route: AppRoutes.home, empty: true, introDone: true);
    sees('Nothing here yet,');
    for (final tab in ['Days off', 'Subjects']) {
      await tapText(tester, tab);
      sees('Nothing here yet,');
    }
    await tapText(tester, 'Add classes');
    sees('Add your classes,');
  });

  testWidgets('no classes today', (tester) async {
    final attendance = await startApp(tester, route: AppRoutes.home);
    attendance.saveWeek(
      attendance.savedWeek.withClasses([
        for (final c in attendance.savedWeek.classes)
          if (c.weekday != DateTime.tuesday) c,
      ]),
    );
    await run(tester, 100);
    sees('No classes today,');
    sees('nothing to skip.');
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('changing one class time, and asking before a reset', (
    tester,
  ) async {
    await startApp(tester, route: AppRoutes.classTimes, empty: true);
    await tapBlock(tester, 'Class 6, 1:15 to 2:05');
    await tapLabel(tester, 'Ends, less');
    sees('Class 6, 1:15 to 2:00');
    await tapLabel(tester, 'Starts, less');
    sees('Class 6, 1:10 to 2:00');
    await tapText(tester, 'Change all classes');
    await tapLabel(tester, 'First class, more');
    sees('This resets the classes you changed one by one.');
    sees('8:00 am');
    await tapText(tester, 'Keep them');
    sees('Class 6, 1:10 to 2:00');
    await tapLabel(tester, 'First class, more');
    await tapText(tester, 'Reset them');
    sees('8:05 am');
    sees('Class 6, 1:20 to 2:10');
    await tapLabel(tester, 'Break after 3, move it');
    sees('Break after 4');
    await tapLabel(tester, 'Break after 4, move it');
    sees('Break after 6'); // Lunch is after 5.
  });

  testWidgets('leaving the grid with changes asks first', (tester) async {
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      introDone: true,
    );
    final before = attendance.savedWeek;
    await tapText(tester, 'Profile');
    await tapText(tester, 'Edit subjects');
    await tapText(tester, 'Timetable');
    await tapLabel(tester, 'Monday, 9:00 to 10:00, empty');
    await tapText(tester, '< Back');
    sees('Leave without saving your changes?');
    await tapText(tester, 'Keep going');
    sees('Done, 16 classes');
    await tapText(tester, '< Back');
    await tapText(tester, 'Throw away');
    expect(attendance.savedWeek.sameAs(before), true);
    await tapText(tester, 'Timetable');
    sees('Done, 15 classes');
    await tapText(tester, '< Back'); // Nothing changed, nothing to ask.
    sees('What do you take?');
  });

  testWidgets('typing replaces the hours that are there', (tester) async {
    await startApp(tester, route: AppRoutes.editSubjects, introDone: true);
    await tapText(tester, 'DBMS');
    for (final row in ['Hours attended', 'Hours held']) {
      final field = find.descendant(
        of: find.ancestor(of: find.text(row), matching: find.byType(TextRow)),
        matching: find.byType(EditableText),
      );
      final controller = tester.widget<EditableText>(field).controller;
      void allSelected() => expect(
        controller.selection.textInside(controller.text),
        controller.text,
      );
      final number = tester.getRect(field);
      await tester.tapAt(number.centerRight - const Offset(8, 0));
      await run(tester, 400);
      expect(controller.text, isNotEmpty);
      allSelected();

      // A 0 stays selected, wherever and however often it is tapped.
      await type(tester, row, '0');
      for (final left in [14.0, 2.0]) {
        await tester.tapAt(number.centerRight - Offset(left, 0));
        await run(tester, 400);
        allSelected();
      }
      // Tapping the name of the row works too.
      FocusManager.instance.primaryFocus!.unfocus();
      await run(tester, 60);
      await tapText(tester, row);
      allSelected();
    }
  });

  testWidgets('clearing marked classes needs a yes', (tester) async {
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      introDone: true,
    );
    attendance.skip(attendance.today.first);
    await tapText(tester, 'Profile');
    await tapText(tester, 'Edit subjects');
    await tapText(tester, 'DBMS');
    await type(tester, 'Hours attended', '0');
    await type(tester, 'Hours held', '0');
    await tapText(tester, 'Save');
    expect(find.textContaining("don't fit the classes"), findsOneWidget);
    await tapText(tester, 'Go back');
    expect(attendance.today.first.isSkipped, true);
    await tapText(tester, 'Save');
    await tapText(tester, 'Clear them');
    expect(attendance.today.first.isSkipped, false);
    expect(attendance.resultFor(attendance.subjects.first).held, 0);
  });

  testWidgets('looking at the week, and editing it from there', (tester) async {
    await startApp(tester, route: AppRoutes.home, introDone: true);
    await tapText(tester, 'Maths');
    await tapText(tester, 'Week');
    sees('Your week,');
    sees('< Today');
    sees('Tue, 11:00 to 12:00'); // The class in focus on Today.
    sees('last one');
    await tapLabel(tester, 'Tuesday, 10:00 to 11:00, DBMS, 3 left');
    sees('Tue, 10:00 to 11:00');
    sees('3 left');

    await tapText(tester, 'Edit');
    await tapLabel(tester, 'Tuesday, 10:00 to 11:00, DBMS');
    await tapText(tester, 'Done, 14 classes');
    sees('Your week,'); // Back where it came from.
    expect(find.bySemanticsLabel(RegExp('^Tuesday.*DBMS')), findsNothing);

    await tapText(tester, 'Share timetable');
    await tapText(tester, '< Week');
    await tapText(tester, '< Today');
    await tapText(tester, 'Profile');
    await tapText(tester, 'More');
    sees('14 classes');
    await tapText(tester, 'Timetable');
    await tapText(tester, '< Profile');
    sees('The small stuff,');
  });

  testWidgets('skips, holidays and an empty timetable in the week', (
    tester,
  ) async {
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      introDone: true,
    );
    attendance.skip(attendance.today.first);
    await tapText(tester, 'Week');
    expect(
      find.bySemanticsLabel('Tuesday, 10:00 to 11:00, DBMS, skipped'),
      findsOneWidget,
    );
    attendance.setHolidayToday(isHoliday: true);
    await run(tester, 100);
    sees('holiday');
    expect(find.bySemanticsLabel(RegExp('^Tuesday, 10')), findsNothing);
    attendance.saveWeek(attendance.savedWeek.withClasses([]));
    await run(tester, 100);
    sees('nothing left to attend.');
    expect(tester.takeException(), null);
    await tapText(tester, '< Today');
    await tapText(tester, 'Profile');
    await tapText(tester, 'More');
    sees('add classes');
  });

  testWidgets('Today breaks up into the week, and nothing is left of it', (
    tester,
  ) async {
    await startApp(tester, route: AppRoutes.home, still: false);
    await tester.tap(find.text('Week'));
    await run(tester, 300);
    sees('Today'); // Both are on screen.
    sees('Your week,');
    await run(tester, 700);
    sees('Your week,');
    expect(find.text('Days off'), findsNothing);
    await tester.tap(find.text('< Today'));
    await run(tester, 100);
    sees('Days off');
    expect(find.text('Your week,'), findsNothing);
  });

  testWidgets('the switches ask for permission', (tester) async {
    final notifications = FakeNotifications(isOn: false, answer: false);
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      introDone: true,
      notifications: notifications,
    );
    expect(notifications.planned, isNotEmpty);
    expect(notifications.timesAsked, 0); // Not at launch.
    // Both are on from an earlier version. Refusing turns them off.
    await tapText(tester, 'Profile');
    expect(notifications.timesAsked, 1);
    expect(attendance.askAfterClass, false);
    expect(attendance.warnWhenLow, false);
    expect(notifications.planned, isEmpty);
    expect(find.textContaining('Allow notifications'), findsOneWidget);

    await tapText(tester, 'Warn when low');
    expect(attendance.warnWhenLow, false);
    notifications.answer = true;
    await tapText(tester, 'Warn when low');
    expect(attendance.warnWhenLow, true);
    expect(attendance.askAfterClass, false);
    expect(find.textContaining('Allow notifications'), findsNothing);
    await tapText(tester, 'Ask after class');
    expect(notifications.timesAsked, 3); // Android already said yes.
    expect(notifications.planned, isNotEmpty);

    await tapText(tester, 'More');
    await tapText(tester, 'Delete data');
    await tapText(tester, 'Tap to confirm');
    expect(notifications.planned, isEmpty);
  });

  testWidgets('a tapped notification opens the right page', (tester) async {
    final notifications = FakeNotifications();
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      introDone: true,
      notifications: notifications,
    );
    await tapText(tester, 'Profile');
    await tapText(tester, 'More');
    notifications.onOpen!(attendance.today[2].recordId);
    await run(tester, 100);
    sees('Go to OS today,');
    notifications.onOpen!('2026-03-17/3'); // A week ago.
    await run(tester, 100);
    expect(find.textContaining('OS today'), findsNothing);
    sees('Skips left');
    notifications.onOpen!(''); // A warning.
    await run(tester, 100);
    expect(tester.takeException(), null);
  });
}
