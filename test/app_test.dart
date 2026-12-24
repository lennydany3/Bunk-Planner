import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/harness.dart';

void main() {
  testWidgets('starts with the intro and light status bar icons', (
    tester,
  ) async {
    await startApp(tester);
    expect(find.text('Can you skip it?'), findsOneWidget);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
  });

  testWidgets('logos and font licences are bundled', (tester) async {
    for (final path in [
      'assets/images/logo.png',
      'assets/images/logo_simple.png',
      'assets/fonts/HankenGrotesk-OFL.txt',
      'assets/fonts/DMMono-OFL.txt',
    ]) {
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
    }
  });
}
