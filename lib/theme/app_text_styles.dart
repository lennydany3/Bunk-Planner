import 'package:flutter/painting.dart';

/// Every text style in the app. Colour comes from the theme or the widget.
abstract final class AppTextStyles {
  static const sansFamily = 'Hanken Grotesk';
  static const monoFamily = 'DM Mono';

  static const _sans = TextStyle(
    fontFamily: sansFamily,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const _mono = TextStyle(
    fontFamily: monoFamily,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static final headline = _sans.copyWith(
    fontSize: 38,
    height: 44 / 38,
    letterSpacing: -1.14,
  );
  static final bigValue = _sans.copyWith(
    fontSize: 32,
    height: 36 / 32,
    letterSpacing: -0.96,
  );
  static final bigRow = _sans.copyWith(fontSize: 26, letterSpacing: -0.65);
  static final row = _sans.copyWith(fontSize: 22, letterSpacing: -0.22);
  static final body = _sans.copyWith(fontSize: 20, height: 28 / 20);
  static final bodySmall = _sans.copyWith(fontSize: 18, height: 26 / 18);

  /// The three steps on the share screen.
  static final step = _sans.copyWith(fontSize: 18, letterSpacing: -0.18);

  /// "39 of 49 attended".
  static final detail = _sans.copyWith(fontSize: 17, height: 24 / 17);

  /// "Uses 1 Maths, 1 DBMS".
  static final note = _sans.copyWith(fontSize: 16, height: 22 / 16);

  /// Terms text on the login screen.
  static final terms = _sans.copyWith(fontSize: 14, height: 20 / 14);

  static final button = _mono.copyWith(fontSize: 15);
  static final label = _mono.copyWith(fontSize: 14, height: 20 / 14);
  static final tabLabel = _mono.copyWith(fontSize: 13, height: 18 / 13);

  /// The "-" and "+" buttons.
  static final stepper = _mono.copyWith(fontSize: 24, height: 33 / 24);

  static final boxedStepper = _mono.copyWith(fontSize: 18);

  /// Everything in the timetable grid.
  static final grid = _mono.copyWith(fontSize: 13, height: 16 / 13);

  /// Text drawn with dots. The size depends on the picture.
  static final dots = _sans.copyWith(
    fontWeight: FontWeight.w500,
    color: const Color(0xFFFFFFFF),
  );
}
