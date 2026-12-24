import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';

/// How far through the intro you are.
class StepBars extends StatelessWidget {
  const StepBars({super.key, required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${step + 1} of $count',
      child: Row(
        spacing: 6,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: ColoredBox(
                color: i <= step ? AppColors.yellow : AppColors.progressOff,
                child: const SizedBox(height: 6),
              ),
            ),
        ],
      ),
    );
  }
}
