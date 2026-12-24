import 'package:bunk_planner/theme/dot_tone.dart';
import 'package:bunk_planner/utils/dot_scene.dart';
import 'package:bunk_planner/widgets/dot_picture.dart';
import 'package:bunk_planner/widgets/pixel_tab_bar.dart';
import 'package:bunk_planner/widgets/slide_bar.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget host(Widget child, {bool still = false, bool ticking = true}) =>
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: TickerMode(
            enabled: ticking,
            child: Align(alignment: Alignment.topLeft, child: child),
          ),
        ),
      );

  Future<void> run(WidgetTester tester, int ms) async {
    for (var i = 0; i < ms; i += 16) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 2)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  group('slide bar', () {
    late int slides;
    Widget bar({bool still = false, bool ticking = true}) => host(
      SizedBox(
        width: 350,
        child: SlideBar(
          label: 'Slide to skip',
          tone: DotTone.skip,
          onSlid: () => slides++,
        ),
      ),
      still: still,
      ticking: ticking,
    );
    setUp(() => slides = 0);

    Future<void> drag(WidgetTester tester, double share) async {
      final gesture = await tester.startGesture(const Offset(28, 28));
      for (var i = 1; i <= 10; i++) {
        await gesture.moveBy(Offset(294 * share / 10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
    }

    testWidgets('letting go early springs back', (tester) async {
      await tester.pumpWidget(bar());
      await drag(tester, 0.8);
      await run(tester, 1000);
      expect(slides, 0);
    });

    testWidgets('letting go late fills first, then runs once', (tester) async {
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments);
          }
          return null;
        },
      );
      await tester.pumpWidget(bar());
      await drag(tester, 0.86);
      await run(tester, 400);
      expect(slides, 0);
      await run(tester, 200);
      expect(slides, 1);
      await run(tester, 1000);
      expect(slides, 1);
      expect(haptics, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.mediumImpact',
      ]);
    });

    testWidgets('reaching the end completes it with the finger still down', (
      tester,
    ) async {
      await tester.pumpWidget(bar());
      final gesture = await tester.startGesture(const Offset(28, 28));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(29.4, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(slides, 0);
      await run(tester, 1100);
      expect(slides, 1);
      // Moving on and letting go must not slide it again.
      await gesture.moveBy(const Offset(-10, 0));
      await gesture.moveBy(const Offset(10, 0));
      await gesture.up();
      await run(tester, 1100);
      expect(slides, 1);
    });

    testWidgets('a tap only hops', (tester) async {
      await tester.pumpWidget(bar());
      await tester.tap(find.byType(SlideBar));
      await run(tester, 1200);
      expect(slides, 0);
    });

    testWidgets('screen readers and the keyboard complete it', (tester) async {
      await tester.pumpWidget(bar());
      tester.semantics.tap(find.semantics.byLabel('Slide to skip'));
      await run(tester, 600);
      expect(slides, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await run(tester, 600);
      expect(slides, 2);
    });

    testWidgets('reduced motion completes at once', (tester) async {
      await tester.pumpWidget(bar(still: true));
      await drag(tester, 0.9);
      await tester.pump();
      await tester.pump();
      expect(slides, 1);
    });

    testWidgets('leaving mid fill does not lose the slide', (tester) async {
      await tester.pumpWidget(bar());
      await drag(tester, 0.9);
      await run(tester, 100);
      expect(slides, 0);
      await tester.pumpWidget(bar(ticking: false));
      await tester.pump();
      expect(slides, 1);
    });
  });

  group('tab bar', () {
    testWidgets('reports taps and marks the open tab', (tester) async {
      var index = 0;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 350,
              child: PixelTabBar(
                index: index,
                tone: DotTone.skip,
                onChanged: (i) => setState(() => index = i),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Subjects'));
      await run(tester, 900);
      expect(index, 2);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Subjects')),
        isSemantics(isSelected: true, isButton: true, hasTapAction: true),
      );
    });
  });

  group('pausing', () {
    Widget picture({bool still = false, bool ticking = true}) => host(
      const SizedBox(
        width: 390,
        height: 321,
        child: DotPicture(
          scene: SemesterScene(attended: 5, held: 8, total: 20),
          tone: DotTone.skip,
          semanticLabel: 'Semester',
        ),
      ),
      still: still,
      ticking: ticking,
    );

    // Counts screen updates over about two seconds.
    Future<int> frames(WidgetTester tester) async {
      var count = 0;
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1)),
        );
        if (SchedulerBinding.instance.hasScheduledFrame) count++;
        await tester.pump(const Duration(milliseconds: 50));
      }
      return count;
    }

    testWidgets('moves when visible', (tester) async {
      await tester.pumpWidget(picture());
      expect(await frames(tester), greaterThan(10));
    });

    testWidgets('stops on a hidden tab or route', (tester) async {
      await tester.pumpWidget(picture());
      await frames(tester);
      await tester.pumpWidget(picture(ticking: false));
      await frames(tester);
      expect(await frames(tester), 0);
    });

    testWidgets('stands still with reduced motion', (tester) async {
      await tester.pumpWidget(picture(still: true));
      await frames(tester);
      expect(await frames(tester), 0);
    });

    testWidgets('stops in the background and comes back', (tester) async {
      await tester.pumpWidget(picture());
      await frames(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await frames(tester);
      expect(await frames(tester), 0);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect(await frames(tester), greaterThan(10));
    });
  });
}
