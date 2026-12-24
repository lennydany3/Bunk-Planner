import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/widgets/dot_picture.dart';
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
    sees('Go to DBMS today,'); // 80% leaves no skips.
  });

  testWidgets('text and picture break up together', (tester) async {
    await startApp(tester, still: false);
    var shot = 0;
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
      if (const bool.hasEnvironment('SHOTS')) {
        await expectGolden(tester, 'tmp_$shot');
        shot++;
      }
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
}
