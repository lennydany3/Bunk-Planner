import 'package:bunk_planner/theme/app_text_styles.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  double width(TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: 'Skip DBMS 75%', style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    addTearDown(painter.dispose);
    return painter.width;
  }

  test('the variable font follows FontWeight', () async {
    final loader = FontLoader(AppTextStyles.sansFamily)
      ..addFont(rootBundle.load('assets/fonts/HankenGrotesk.ttf'));
    await loader.load();

    final style = AppTextStyles.headline;
    final regular = width(style);
    final medium = width(style.copyWith(fontWeight: FontWeight.w500));
    final black = width(style.copyWith(fontWeight: FontWeight.w900));
    expect(medium, greaterThan(regular));
    expect(black, greaterThan(medium));
  });
}
