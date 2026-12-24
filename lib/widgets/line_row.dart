import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'tap_target.dart';

/// A list row with a thin line under it. [height] includes the line.
class LineRow extends StatelessWidget {
  const LineRow({
    super.key,
    required this.height,
    required this.title,
    this.titleStyle,
    this.fitTitle = false,
    this.leading,
    this.leadingWidth = 44,
    this.leadingStyle,
    this.trailing,
    this.trailingColor,
    this.end,
    this.color = AppColors.white,
    this.onTap,
    this.selected,
    this.expanded,
  });

  static const line = BorderSide(color: AppColors.line);

  static final _mono = AppTextStyles.button.copyWith(letterSpacing: -0.22);

  final double height;
  final String title;
  final TextStyle? titleStyle;

  /// Shrinks a long title instead of cutting it off. For fixed copy only.
  final bool fitTitle;
  final String? leading;
  final double leadingWidth;
  final TextStyle? leadingStyle;

  /// The word on the right, such as "3 left".
  final String? trailing;
  final Color? trailingColor;

  /// Comes after [trailing].
  final Widget? end;

  /// Colour of all text, unless a style says otherwise.
  final Color color;

  /// Null for rows that only show something.
  final VoidCallback? onTap;
  final bool? selected;
  final bool? expanded;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final titleText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: titleStyle ?? AppTextStyles.row,
    );
    final row = Container(
      height: height,
      decoration: const BoxDecoration(border: Border(bottom: line)),
      child: AnimatedDefaultTextStyle(
        duration: still ? Duration.zero : const Duration(milliseconds: 250),
        style: TextStyle(color: color),
        child: Row(
          children: [
            if (leading case final text?)
              SizedBox(
                width: leadingWidth,
                child: Padding(
                  padding: EdgeInsets.only(top: leadingStyle == null ? 1 : 0),
                  child: Text(text, maxLines: 1, style: leadingStyle ?? _mono),
                ),
              ),
            Expanded(
              child: fitTitle
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: titleText,
                    )
                  : titleText,
            ),
            if (trailing case final text?)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 1),
                child: Text(
                  text,
                  maxLines: 1,
                  style: _mono.copyWith(color: trailingColor),
                ),
              ),
            ?end,
          ],
        ),
      ),
    );
    final label = [?leading, title, ?trailing].join(', ');
    if (onTap case final onTap?) {
      return TapTarget(
        semanticLabel: label,
        selected: selected,
        expanded: expanded,
        onActivate: onTap,
        child: row,
      );
    }
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: row,
    );
  }
}
