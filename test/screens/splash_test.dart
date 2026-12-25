import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/screens/splash/widgets/splash_painter.dart';
import 'package:bunk_planner/theme/app_colors.dart';
import 'package:bunk_planner/utils/splash_frame.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  final splash = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is SplashPainter,
  );

  testWidgets('the logo plays once, and taps wait for it', (tester) async {
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      still: false,
      showSplash: true,
    );
    expect(splash, findsOneWidget);
    await tester.tap(find.text('Maths'), warnIfMissed: false);
    await run(tester, 100);
    expect(attendance.focused!.subject.name, 'DBMS');
    await run(tester, splashMs);
    expect(splash, findsNothing);
    await tapText(tester, 'Maths');
    expect(attendance.focused!.subject.name, 'Maths');
  });

  testWidgets('reduced motion goes straight to the page', (tester) async {
    await startApp(tester, route: AppRoutes.home, showSplash: true);
    expect(splash, findsNothing);
  });

  test('starts as the logo alone, and ends with nothing in the way', () {
    for (var row = 0; row < splashRows; row++) {
      for (var column = 0; column < splashColumns; column++) {
        expect(
          logoColor(column, row, 0) == SplashColor.yellow,
          splashLogo[row][column] == '#',
        );
      }
      for (var away = 0; away < splashLoose; away++) {
        expect(isLoose(away, row, 0), false);
      }
    }
    for (var by = 0; by < 40; by++) {
      for (var bx = 0; bx < 40; bx++) {
        expect(pageSquare(bx, by, by / 40, 0), SplashSquare.closed);
        expect(
          pageSquare(bx, by, by / 40, splashMs.toDouble()),
          SplashSquare.open,
        );
      }
    }
  });

  testWidgets('frames', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1600, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          child: ColoredBox(
            color: AppColors.greyHeadline, // The page behind it.
            child: Row(
              spacing: 13,
              children: [
                for (final ms in [0, 420, 700, 1120])
                  Expanded(
                    child: ClipRect(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: SplashPainter(
                          AlwaysStoppedAnimation(ms / splashMs),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(ColoredBox),
      matchesGoldenFile('goldens/own_splash.png'),
    );
  });
}
