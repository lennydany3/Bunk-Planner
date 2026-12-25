import 'dart:async';

import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/config/sample_data.dart';
import 'package:bunk_planner/models/reader_problem.dart';
import 'package:bunk_planner/services/account_service.dart';
import 'package:bunk_planner/widgets/tap_target.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_cloud.dart';
import '../support/fake_photos.dart';
import '../support/fakes.dart';
import 'harness.dart';

/// Every screen on small and large phones, with large text and system bars.
void main() {
  const bars = EdgeInsets.only(top: 24, bottom: 24);
  const phones = [
    (Size(360, 640), 1.0, 2.0, EdgeInsets.zero),
    (Size(360, 640), 1.3, 3.0, bars),
    (Size(390, 844), 1.3, 3.0, bars),
    (Size(412, 915), 1.0, 2.625, bars),
    (Size(412, 915), 1.3, 2.625, bars),
  ];

  for (final (size, scale, ratio, insets) in phones) {
    final phone = '${size.width.round()} x ${size.height.round()}, text $scale';

    void check(WidgetTester tester, String page) =>
        checkPage(tester, size, page);

    void expectReachable(String text, String page) =>
        expect(find.text(text).hitTestable(), findsOneWidget, reason: page);

    testWidgets('intro at $phone', (tester) async {
      await startApp(
        tester,
        hasBackup: false,
        size: size,
        textScale: scale,
        pixelRatio: ratio,
        insets: insets,
      );
      check(tester, 'onboarding 1');
      await slide(tester, 'Slide to continue');
      check(tester, 'onboarding 2');
      await slide(tester, 'Slide to continue');
      check(tester, 'onboarding 3');
      await slide(tester, 'Slide to start');
      check(tester, 'notifications');
      expectReachable('Allow notifications', 'notifications');
      await tapText(tester, 'Not now');
      check(tester, 'login');
      expect(
        find.textContaining('Sign in to back up').hitTestable(),
        findsOneWidget,
      );
      await tapText(tester, 'Continue with Google');
      check(tester, 'login, later');
      expect(
        find.textContaining('Backup is coming later.').hitTestable(),
        findsOneWidget,
      );
      await tapText(tester, 'Continue without account');
      check(tester, 'minimum');
      await tapText(tester, 'Continue');
      check(tester, 'timetable');
      expectReachable('Type it in myself', 'timetable');
      await tapText(tester, 'Upload timetable photo');
      check(tester, 'timetable, photos off');
      expectReachable('Type it in myself', 'timetable, photos off');
    });

    testWidgets('a class that is over at $phone', (tester) async {
      final attendance = await startApp(
        tester,
        route: AppRoutes.home,
        clock: () => DateTime(2026, 3, 24, 18),
        size: size,
        textScale: scale,
        pixelRatio: ratio,
        insets: insets,
      );
      check(tester, 'did you go');
      expectReachable('Went', 'did you go');
      expectReachable('Skipped', 'did you go');
      await tapText(tester, 'Skipped');
      check(tester, 'skipped picked');
      await tester.ensureVisible(find.text('Went'));
      await tapText(tester, 'Went');
      check(tester, 'went picked');
      await slide(tester, 'Slide to mark went');
      check(tester, 'went');
      expectReachable('Undo', 'went');
      // Added at 12:30, when DBMS was over.
      attendance.replaceTimetable(
        sampleTimetable(DateTime(2026, 3, 24, 12, 30)),
      );
      await run(tester, 100);
      await tester.ensureVisible(find.text('DBMS'));
      await tapText(tester, 'DBMS');
      expect(find.text('Not counted yet.'), findsOneWidget);
      check(tester, 'not counted');
    });

    testWidgets('tabs at $phone', (tester) async {
      final notifications = FakeNotifications();
      await startApp(
        tester,
        notifications: notifications,
        route: AppRoutes.home,
        size: size,
        textScale: scale,
        pixelRatio: ratio,
        insets: insets,
      );
      check(tester, 'today');
      // On small phones the list scrolls.
      await tester.ensureVisible(find.text('On duty'));
      await run(tester, 40);
      expectReachable('On duty', 'today');
      for (final choice in ['Class cancelled', 'On duty', 'Holiday today']) {
        await tapText(tester, choice);
        check(tester, 'today, $choice');
      }
      await tapText(tester, 'Holiday today');
      await slide(tester, 'Slide to skip');
      check(tester, 'today, skipped');
      expectReachable('Undo', 'today, skipped');
      await tapText(tester, 'Days off');
      check(tester, 'days off');
      for (final day in ['Wednesday', 'Thursday', 'Friday']) {
        await tester.ensureVisible(find.text(day));
        await tapText(tester, day);
        check(tester, 'days off, $day');
      }
      await tapText(tester, 'Subjects');
      check(tester, 'subjects');
      await tapText(tester, 'Profile');
      check(tester, 'profile');
      // The line for when Android does not allow notifications.
      notifications
        ..isOn = false
        ..answer = false;
      await tester.ensureVisible(find.text('Ask after class'));
      await tapText(tester, 'Ask after class');
      await tester.ensureVisible(find.text('Ask after class'));
      await tapText(tester, 'Ask after class');
      final line = find.textContaining('Allow notifications');
      await tester.ensureVisible(line);
      await run(tester, 40);
      expect(line.hitTestable(), findsOneWidget);
      check(tester, 'profile, refused');
      await tapText(tester, 'More');
      check(tester, 'more');
      await tapText(tester, 'Delete data');
      check(tester, 'more, confirming');
      await tapText(tester, 'Share timetable');
      await run(tester, 800);
      check(tester, 'share');
      expectReachable('Send image', 'share');
      expectReachable('Send link', 'share');
    });
  }

  for (final (size, scale, ratio, insets) in phones) {
    testWidgets(
      'photo at ${size.width.round()} x ${size.height.round()}, text $scale',
      (tester) async {
        void check(String page) => checkPage(tester, size, page);
        final reader = FakeReader()
          ..problems.add(const ReaderException(ReaderProblem.busy, seconds: 1));
        final answer = Completer<void>();
        reader.wait = answer.future;
        await startApp(
          tester,
          route: AppRoutes.addTimetable,
          empty: true,
          accounts: FakeAccounts(),
          reader: reader,
          size: size,
          textScale: scale,
          pixelRatio: ratio,
          insets: insets,
        );
        check('add');
        await tapText(tester, 'Upload timetable photo');
        check('sign in');
        await tapText(tester, 'Continue with Google');
        check('camera or gallery');
        await tapText(tester, 'Camera');
        check('reading');
        answer.complete();
        await run(tester, 200);
        check('busy');
        await run(tester, 1000);
        await tapText(tester, 'Try again');
        await run(tester, 300);
        check('elective');
        await tapText(tester, 'Wearable Technology');
        await tapText(tester, 'Continue');
        await tapText(tester, 'Artificial Neural Networks');
        await tapText(tester, 'Continue');
        await run(tester, 300);
        for (final yes in [
          'Yes, Monday', 'Yes, ML', 'Yes, together', 'Yes, it counts', //
          'That is right',
        ]) {
          check('question, $yes');
          await tester.ensureVisible(find.text(yes));
          await tapText(tester, yes);
        }
        check('all checked');
        await tapText(tester, '< Back');
        check('leaving');
        await tapText(tester, 'Keep going');
        await tapBlock(tester, RegExp('^Monday, 8:00'));
        await run(tester, 100);
        check('pick subject');
      },
    );
  }

  for (final (size, scale, ratio, insets) in phones) {
    testWidgets(
      'backup at ${size.width.round()} x ${size.height.round()}, text $scale',
      (tester) async {
        Future<void> open(
          String route, {
          bool signedIn = false,
          FakeCloud? cloud,
          FakeAccounts? accounts,
        }) => startApp(
          tester,
          route: route,
          introDone: true,
          signedIn: signedIn,
          cloud: cloud,
          accounts: accounts,
          size: size,
          textScale: scale,
          pixelRatio: ratio,
          insets: insets,
        );

        for (final problem in [const AccountOffline(), StateError('test')]) {
          await open(
            AppRoutes.login,
            accounts: FakeAccounts()..problem = problem,
          );
          await tapText(tester, 'Continue with Google');
          if (problem is StateError) tester.takeException();
          checkPage(tester, size, 'login, $problem');
        }

        await open(AppRoutes.login, cloud: otherBackup());
        await tapText(tester, 'Continue with Google');
        await run(tester, 600);
        checkPage(tester, size, 'keep which');
        for (final (choice, button) in [
          ('Google backup', 'Keep the backup'),
          ('This phone', 'Keep this phone'),
        ]) {
          await tester.ensureVisible(find.text(choice));
          await tapText(tester, choice);
          checkPage(tester, size, 'keep which, $choice');
          expect(find.text(button).hitTestable(), findsOneWidget);
        }

        await open(AppRoutes.profileMore, signedIn: true);
        checkPage(tester, size, 'more, signed in');
        await tapText(tester, 'Delete data');
        checkPage(tester, size, 'more, deleting');
        for (final text in ['Phone and account', 'This phone']) {
          expect(find.text(text).hitTestable(), findsOneWidget);
        }
      },
    );
  }

  for (final (size, scale, ratio, insets) in phones) {
    testWidgets(
      'editing at ${size.width.round()} x ${size.height.round()}, text $scale',
      (tester) async {
        Future<void> open(String route) => startApp(
          tester,
          route: route,
          introDone: true,
          size: size,
          textScale: scale,
          pixelRatio: ratio,
          insets: insets,
        );
        Future<void> show(String text) async {
          await tester.ensureVisible(find.text(text));
          await tapText(tester, text);
          checkPage(tester, size, 'after $text');
        }

        await open(AppRoutes.editSubjects);
        checkPage(tester, size, 'subjects');
        await show('ML Lab');
        // With the keyboard open.
        tester.view.viewInsets = FakeViewPadding(bottom: 280 * ratio);
        await run(tester, 100);
        expect(tester.takeException(), null);
        tester.view.viewInsets = FakeViewPadding.zero;
        await run(tester, 100);
        await show('Remove');
        await show('< Back');
        await show('Timetable');
        await tester.longPress(
          find.bySemanticsLabel(RegExp('^Tuesday, 9.*')).first,
        );
        await run(tester, 100);
        checkPage(tester, size, 'grid');
        await show('+ Sat');
        await show('Times');
        await show('Lunch after 3');
        await tapBlock(tester, RegExp('^Class 2,'));
        checkPage(tester, size, 'one class time');
        await show('Save');
        await show('+ New');
        await show('Add');
        await open(AppRoutes.editDetails);
        checkPage(tester, size, 'details');
        await show('Semester ends');
        for (final text in ['April 2026', '30', 'Not sure yet']) {
          await tester.ensureVisible(find.text(text));
          await run(tester, 40);
          expect(find.text(text).hitTestable(), findsOneWidget, reason: text);
        }
        checkPage(tester, size, 'calendar');
      },
    );

    testWidgets(
      'a full week at ${size.width.round()} x ${size.height.round()}, '
      'text $scale',
      (tester) async {
        await startApp(
          tester,
          route: AppRoutes.fillWeek,
          withDesignWeek: true,
          size: size,
          textScale: scale,
          pixelRatio: ratio,
          insets: insets,
        );
        checkPage(tester, size, 'grid');
        await tapText(tester, '+ Sat');
        checkPage(tester, size, 'grid with Saturday');
        for (final text in ['+ New', 'Times', 'Done, 28 classes']) {
          expect(find.text(text).hitTestable(), findsOneWidget, reason: text);
        }

        await startApp(
          tester,
          route: AppRoutes.week,
          withDesignWeek: true,
          size: size,
          textScale: scale,
          pixelRatio: ratio,
          insets: insets,
        );
        checkPage(tester, size, 'week');
        for (final text in ['Edit', '< Today', 'Share timetable']) {
          expect(find.text(text).hitTestable(), findsOneWidget, reason: text);
        }
      },
    );
  }

  testWidgets('no data does not crash any tab', (tester) async {
    await startApp(tester, route: AppRoutes.home, empty: true);
    for (final tab in ['Days off', 'Subjects', 'Profile', 'Today']) {
      await tapText(tester, tab);
      expect(tester.takeException(), null, reason: tab);
    }
  });
}

/// Nothing overflows or is cut off, and everything can be tapped.
void checkPage(WidgetTester tester, Size size, String page) {
  expect(tester.takeException(), null, reason: '$page overflows');
  for (final text in tester.renderObjectList<RenderParagraph>(
    find.byType(RichText),
  )) {
    final reason = '$page cuts off "${text.text.toPlainText()}"';
    expect(text.didExceedMaxLines, false, reason: reason);
  }
  final targets = find.byType(TapTarget).hitTestable();
  expect(targets, findsWidgets, reason: page);
  for (final element in targets.evaluate()) {
    final box = element.renderObject! as RenderBox;
    final area = box.localToGlobal(Offset.zero) & box.size;
    final label = (element.widget as TapTarget).semanticLabel;
    final reason = '$page: $label at $area';
    expect(area.left, greaterThanOrEqualTo(0), reason: reason);
    expect(area.right, lessThanOrEqualTo(size.width), reason: reason);
    expect(box.size.width, greaterThanOrEqualTo(44), reason: reason);
    expect(box.size.height, greaterThanOrEqualTo(44), reason: reason);
  }
}
