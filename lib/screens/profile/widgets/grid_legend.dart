import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Explains the semester grid, with the overall percentage on the right.
class GridLegend extends StatelessWidget {
  const GridLegend({super.key, required this.percent});

  final String percent;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.label.copyWith(color: AppColors.greySoft);
    return Row(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                const _Mark(size: 12, solid: true),
                const SizedBox(width: 8),
                Text('went', style: style),
                const SizedBox(width: 16),
                const _Mark(size: 12, solid: false),
                const SizedBox(width: 8),
                Text('missed', style: style),
                const SizedBox(width: 18),
                const _Mark(size: 5, solid: true),
                const SizedBox(width: 8),
                Text('to come', style: style),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(percent, style: style.copyWith(color: AppColors.white)),
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.size, required this.solid});

  final double size;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: solid ? AppColors.yellow : null,
        border: solid ? null : Border.all(color: AppColors.yellow, width: 2),
      ),
    );
  }
}
