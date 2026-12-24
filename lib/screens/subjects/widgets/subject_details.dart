import 'package:flutter/widgets.dart';

import '../../../theme/app_text_styles.dart';
import '../../../theme/dot_tone.dart';
import '../../../utils/attendance_calculator.dart';
import '../../../utils/dot_scene.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/dot_picture.dart';
import '../../../widgets/line_row.dart';
import '../../../widgets/text_action.dart';

/// What opens under a subject: the skips left as a big number, the totals and
/// two buttons to add a class.
class SubjectDetails extends StatelessWidget {
  const SubjectDetails({
    super.key,
    required this.result,
    required this.onAttended,
    required this.onMissed,
    this.onUndo,
    this.numberKey,
  });

  final AttendanceResult result;
  final VoidCallback onAttended;
  final VoidCallback onMissed;

  /// Null when nothing was added today.
  final VoidCallback? onUndo;
  final Key? numberKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 11, bottom: 23),
      decoration: const BoxDecoration(border: Border(bottom: LineRow.line)),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: DotPicture(
              key: numberKey,
              scene: TextScene('${result.skipsLeft}'),
              tone: result.skipsLeft > 0 ? DotTone.skip : DotTone.go,
              eatenEdge: false,
              semanticLabel: null, // The row above already says it.
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${result.attended} of ${result.held} attended',
                  style: AppTextStyles.detail,
                ),
              ),
              Text(result.percentLabel, style: AppTextStyles.button),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: AppButton.outlined(
                  '+1 attended',
                  height: 48,
                  onPressed: onAttended,
                ),
              ),
              Expanded(
                child: AppButton.outlined(
                  '+1 missed',
                  height: 48,
                  onPressed: onMissed,
                ),
              ),
            ],
          ),
          if (onUndo case final onUndo?)
            TextAction('Undo last', underlined: true, onTap: onUndo),
        ],
      ),
    );
  }
}
