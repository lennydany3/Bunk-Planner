import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'tap_target.dart';

/// The text and the touch area of one class or empty cell in the grid.
class WeekGridCell extends StatelessWidget {
  const WeekGridCell({
    super.key,
    required this.code,
    required this.label,
    required this.isChosen,
    required this.isPlaced,
    this.isLit = false,
    required this.onTap,
    required this.onHold,
  });

  /// Empty space at the right and bottom of each cell.
  static const gap = 3.0;

  /// Null for an empty cell.
  final String? code;
  final String label;
  final bool isChosen;

  /// Off for a cell with a class at another time in it.
  final bool isPlaced;

  /// Black on white, for a cell that needs a look.
  final bool isLit;
  final VoidCallback onTap;
  final VoidCallback? onHold;

  @override
  Widget build(BuildContext context) {
    return TapTarget(
      semanticLabel: label,
      selected: isChosen,
      onActivate: onTap,
      onLongPress: onHold,
      child: Padding(
        padding: const EdgeInsets.only(right: gap, bottom: gap),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isLit ? AppColors.white : null,
            border: isPlaced ? null : Border.all(color: AppColors.line),
          ),
          child: switch (code) {
            null => const Center(
              child: SizedBox.square(
                dimension: 3,
                child: ColoredBox(color: AppColors.greyHeadline),
              ),
            ),
            final code => Padding(
              padding: const EdgeInsets.fromLTRB(2, 9, 2, 0),
              child: GridText(
                code,
                color: isChosen || isLit
                    ? AppColors.black
                    : isPlaced
                    ? AppColors.white
                    : AppColors.greyHeadline,
                alignment: Alignment.topCenter,
              ),
            ),
          },
        ),
      ),
    );
  }
}

/// Small text that shrinks to fit its column.
class GridText extends StatelessWidget {
  const GridText(
    this.text, {
    super.key,
    required this.color,
    this.alignment = Alignment.topCenter,
    this.semanticLabel,
    this.isCrossedOut = false,
  });

  final String text;
  final Color color;
  final Alignment alignment;
  final String? semanticLabel;
  final bool isCrossedOut;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(
      text,
      maxLines: 1,
      semanticsLabel: semanticLabel,
      style: AppTextStyles.grid.copyWith(
        color: color,
        decoration: isCrossedOut ? TextDecoration.lineThrough : null,
        decorationColor: color,
      ),
    ),
  );
}
