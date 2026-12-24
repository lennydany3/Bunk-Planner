import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/widgets/dot_picture.dart';
import 'package:bunk_planner/widgets/text_row.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  void sees(String text) => expect(find.text(text), findsOneWidget);

  testWidgets('the whole intro, with animations, keeps one picture', (
    tester,
  ) async {
    await startApp(tester, still: false);
    final picture = tester.state(find.byType(DotPicture));
    void samePicture() =>
        expect(tester.state(find.byType(DotPicture)), same(picture));

    sees('Can you skip it?');
    await slide(tester, 'Slide to continue');
    sees('Skipped too much?');
    await slide(tester, 'Slide to continue');
    sees('Going home?');
    await slide(tester, 'Slide to start');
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
    sees('What do you take?');
  });

  testWidgets('text and picture break up together', (tester) async {
    await startApp(tester, still: false);
    for (final (from, to, label) in [
      ('Can you skip it?', 'Skipped too much?', 'Slide to continue'),
      ('Skipped too much?', 'Going home?', 'Slide to continue'),
      ('Going home?', 'Save your skips,', 'Slide to start'),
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
    sees('Save your skips,');
    await tester.binding.handlePopRoute();
    await run(tester, 100);
    sees('Going home?');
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

  testWidgets('typing in a timetable from the intro to Today', (tester) async {
    final attendance = await startApp(tester, empty: true);
    await tapText(tester, 'Skip intro');
    await tapText(tester, 'Continue without account');
    await tapText(tester, 'Continue');
    await tapText(tester, 'Type it in myself');

    await tapText(tester, 'Add subject');
    await tapText(tester, 'Save');
    sees('Give it a name.');
    await type(tester, 'Name', ' Physics ');
    await type(tester, 'Hours attended', '50');
    await type(tester, 'Hours held', '49');
    sees("You can't attend more than were held.");
    await tapText(tester, 'Save');
    sees('Hours held'); // Still here.
    await type(tester, 'Hours attended', '39');
    sees('79.6%, 3 left');
    await tapText(tester, 'Save');
    sees('no classes');

    await tapText(tester, 'Add subject');
    await type(tester, 'Name', 'physics');
    await tapText(tester, 'Save');
    sees('You already have that one.');
    await type(tester, 'Name', 'Lab');
    await tester.tap(find.bySemanticsLabel('Hours per class, more'));
    await tapText(tester, 'Save');

    await tapText(tester, 'Continue');
    sees('When are they?');
    await tapText(tester, 'Tuesday');
    await tapText(tester, 'Add class');
    sees('9:00 am');
    sees('60 min');
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.bySemanticsLabel('Starts, more'));
    }
    await run(tester, 60);
    sees('10:00 am');
    await tapText(tester, 'Save');
    await tapText(tester, 'Add class');
    sees('11:00 am'); // Straight after the class before.
    await tester.tap(find.bySemanticsLabel('Subject, more'));
    await run(tester, 60);
    sees('120 min'); // Two hours for the lab.
    await tapText(tester, 'Save');
    await tapText(tester, 'Done');
    sees('2 classes');

    await tapText(tester, 'Continue');
    await type(tester, 'Name', 'Asha');
    expect(find.text('not set'), findsNWidgets(2));
    await tester.tap(find.bySemanticsLabel('Last month, more'));
    await run(tester, 60);
    sees('Jul 2026');
    await tester.tap(find.bySemanticsLabel('Last day, less'));
    await run(tester, 60);
    sees('Thu 30 Jul');
    await tapText(tester, 'Done');

    sees('Skip Physics today,');
    sees('3 skips left.');
    sees('Lab');
    expect(attendance.introDone, true);
    expect(attendance.personName, 'Asha');
    expect(attendance.semesterEnds, DateTime.utc(2026, 7, 30));
  });

  testWidgets('holding a stepper keeps it going', (tester) async {
    await startApp(tester, route: AppRoutes.editDetails);
    sees('Thu 30 Apr');
    final hold = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('Last day, more')),
    );
    await run(tester, 1500);
    await hold.up();
    await run(tester, 60);
    expect(find.text('Thu 30 Apr'), findsNothing);
    expect(find.text('May 2026'), findsOneWidget);
    final value = find.textContaining('May').evaluate().length;
    await run(tester, 500);
    expect(find.textContaining('May').evaluate().length, value);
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
    await tapText(tester, 'Continue');
    await tapText(tester, 'Tuesday');
    await tapText(tester, 'Maths');
    await tapText(tester, 'Remove');
    await tapText(tester, 'Tap to confirm');
    await tapText(tester, 'Done');
    sees('2 classes');
    await tapText(tester, 'Done');
    sees('4'); // Subjects on the Profile tile.
    await tapText(tester, 'Today');
    expect(find.text('Maths'), findsNothing);
    expect(find.text('OS'), findsNothing);
  });

  testWidgets('a cancelled class and a holiday, with undo', (tester) async {
    final attendance = await startApp(tester, route: AppRoutes.home);
    await tapText(tester, 'Class cancelled');
    sees('DBMS is cancelled,');
    sees('cancelled');
    expect(find.text('Class cancelled'), findsNothing);
    await tapText(tester, 'Undo');
    sees('Skip DBMS today,');
    await tapText(tester, 'Holiday today');
    sees("It's a holiday,");
    sees('nothing counts.');
    expect(attendance.isHolidayToday, true);
    await tapText(tester, 'Undo');
    sees('Skip DBMS today,');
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
    sees('What do you take?');
  });

  testWidgets('no classes today', (tester) async {
    final attendance = await startApp(tester, route: AppRoutes.home);
    for (final slot in attendance.classesOn(DateTime.tuesday)) {
      attendance.removeClass(slot);
    }
    await run(tester, 100);
    sees('No classes today,');
    sees('nothing to skip.');
    expect(find.text('Undo'), findsNothing);
  });
}
