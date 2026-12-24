import 'package:bunk_planner/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (width, height, scale) in [
    (390.0, 844.0, 1.0),
    (360.0, 640.0, 1.3),
  ]) {
    testWidgets('app starts at $width x $height, text $scale', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, height);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await tester.pumpWidget(const BunkPlannerApp());
      expect(find.text('Foundation check'), findsOneWidget);
      expect(tester.takeException(), null);
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.light,
      );
    });
  }

  testWidgets('scene sheets, logos and font licences are bundled', (
    tester,
  ) async {
    for (final path in [
      for (final scene in ['road', 'door', 'class', 'train', 'gate'])
        'assets/scenes/$scene.jpg',
      'assets/images/logo.png',
      'assets/images/logo_simple.png',
      'assets/fonts/HankenGrotesk-OFL.txt',
      'assets/fonts/DMMono-OFL.txt',
    ]) {
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
    }
  });
}
