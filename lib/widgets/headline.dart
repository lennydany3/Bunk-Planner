import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// The big two line answer. Shrinks instead of wrapping.
class Headline extends StatelessWidget {
  const Headline(this.line1, this.line2, {super.key});

  final String line1;
  final String? line2;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.headline.copyWith(color: AppColors.white);
    return Semantics(
      header: true,
      liveRegion: true,
      label: [line1, ?line2].join(' '),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line1, maxLines: 1, style: style),
            if (line2 case final text?)
              Text(
                text,
                maxLines: 1,
                style: style.copyWith(color: AppColors.greyHeadline),
              ),
          ],
        ),
      ),
    );
  }
}
