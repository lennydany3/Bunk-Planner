import 'package:flutter/widgets.dart';

import '../../../providers/photo_reader.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/line_row.dart';

/// What is really going on, one row for each step.
class ReadingSteps extends StatelessWidget {
  const ReadingSteps({super.key, required this.step});

  final ReadingStep step;

  static const _rows = [
    (ReadingStep.shrinking, 'Photo made smaller'),
    (ReadingStep.reading, 'Reading the table'),
    (ReadingStep.checking, 'Checking the times'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (own, title) in _rows)
          LineRow(
            height: 48,
            title: title,
            fitTitle: true,
            trailing: own == step
                ? 'now'
                : own.index < step.index
                ? 'done'
                : 'next',
            color: own == step ? AppColors.white : AppColors.greyHeadline,
          ),
      ],
    );
  }
}
