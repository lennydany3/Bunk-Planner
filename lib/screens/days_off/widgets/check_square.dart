import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';

/// A square checkbox. The row around it handles taps and semantics.
class CheckSquare extends StatelessWidget {
  const CheckSquare({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(
          color: checked ? AppColors.white : AppColors.greyHeadline,
          width: 2,
        ),
      ),
      child: checked ? const ColoredBox(color: AppColors.white) : null,
    );
  }
}
