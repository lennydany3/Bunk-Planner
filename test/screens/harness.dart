import 'dart:ui' as ui;

import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/config/sample_data.dart';
import 'package:bunk_planner/main.dart';
import 'package:bunk_planner/models/timetable_data.dart';
import 'package:bunk_planner/providers/attendance_provider.dart';
import 'package:bunk_planner/services/clip_loader.dart';
import 'package:bunk_planner/utils/dot_scene.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

final _page = GlobalKey();
bool _loaded = false;

/// Starts the real app on [route] with the sample data.
Future<AttendanceProvider> startApp(
  WidgetTester tester, {
  String route = AppRoutes.initial,
  Size size = const Size(390, 844),
  double pixelRatio = 2,
  double textScale = 1,
  EdgeInsets insets = EdgeInsets.zero,
  bool still = true,
  bool signedIn = false,
  TimetableData data = sampleData,
}) async {
  tester.view
    ..devicePixelRatio = pixelRatio
    ..physicalSize = size * pixelRatio
    ..padding = FakeViewPadding(
      top: insets.top * pixelRatio,
      bottom: insets.bottom * pixelRatio,
    );
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: still,
    );
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  if (!_loaded) {
    _loaded = true;
    await tester.runAsync(() async {
      for (final (family, file) in [
        ('Hanken Grotesk', 'HankenGrotesk'),
        ('DM Mono', 'DMMono-Medium'),
      ]) {
        final font = rootBundle.load('assets/fonts/$file.ttf');
        await (FontLoader(family)..addFont(font)).load();
      }
      await Future.wait(DotClip.values.map(ClipLoader.load));
    });
  }

  final attendance = AttendanceProvider(data, signedIn: signedIn);
  addTearDown(attendance.dispose);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _page,
      child: ChangeNotifierProvider.value(
        value: attendance,
        child: BunkPlannerApp(initialRoute: route),
      ),
    ),
  );
  await run(tester, 200);
  return attendance;
}

/// Lets [ms] pass on screen, with real time for decoding images.
Future<void> run(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms; i += 20) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).hitTestable());
  await run(tester, 200);
}

Future<void> slide(WidgetTester tester, String label) async {
  await tester.drag(find.bySemanticsLabel(label), const Offset(400, 0));
  await run(tester, 700);
}

/// Compares the page with `goldens/<name>.png`, at 2 pixels per point like
/// the design PNGs.
Future<void> expectGolden(WidgetTester tester, String name) async {
  final box =
      _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ui.Image image;
  await tester.runAsync(() async => image = await box.toImage(pixelRatio: 2));
  await expectLater(
    image,
    matchesGoldenFile('goldens/$name.png'),
  );
  image.dispose();
}
