import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/widgets/tap_target.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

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
    });

    testWidgets('tabs at $phone', (tester) async {
      await startApp(
        tester,
        route: AppRoutes.home,
        size: size,
        textScale: scale,
        pixelRatio: ratio,
        insets: insets,
      );
      check(tester, 'today');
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
      await tapText(tester, 'More');
      check(tester, 'more');
      await tapText(tester, 'Delete data');
      check(tester, 'more, confirming');
      await tapText(tester, 'Share timetable');
      await run(tester, 800);
      check(tester, 'share');
      expectReachable('Send to class group', 'share');
    });
  }

  for (final (size, scale, ratio, insets) in phones) {
    testWidgets(
      'editing at ${size.width.round()} x ${size.height.round()}, text $scale',
      (tester) async {
        Future<void> open(String route) => startApp(
          tester,
          route: route,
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
        await show('Continue');
        await show('Tuesday');
        await show('ML Lab');
        await show('Save');
        await show('Done');
        await show('Continue');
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
    expect(area.width, greaterThanOrEqualTo(44), reason: reason);
    expect(area.height, greaterThanOrEqualTo(44), reason: reason);
  }
}
