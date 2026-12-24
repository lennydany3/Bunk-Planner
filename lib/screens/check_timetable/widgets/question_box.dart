import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/dates.dart';
import '../../../utils/photo_question.dart';
import '../../../utils/week_draft.dart';
import '../../../widgets/app_button.dart';

/// One doubt about the photo, with two buttons.
class QuestionBox extends StatefulWidget {
  const QuestionBox({
    super.key,
    required this.question,
    required this.draft,
    required this.onYes,
    required this.onAnswer,
    required this.onPick,
    required this.onChangeTimes,
  });

  final PhotoQuestion question;
  final WeekDraft draft;
  final VoidCallback onYes;

  /// The second button, if it is an answer as well.
  final VoidCallback onAnswer;
  final ValueChanged<GridCell> onPick;
  final VoidCallback onChangeTimes;

  @override
  State<QuestionBox> createState() => _QuestionBoxState();
}

class _QuestionBoxState extends State<QuestionBox> {
  /// They want to change the grid themselves.
  bool _hasHint = false;

  void _second() {
    switch (widget.question.second) {
      case SecondButton.answer:
        widget.onAnswer();
      case SecondButton.pickSubject:
        widget.onPick(widget.question.cells.first);
      case SecondButton.changeTimes:
        widget.onChangeTimes();
      case SecondButton.tapGrid:
        setState(() => _hasHint = true);
      case SecondButton.none:
    }
  }

  /// For example "Thu, 1:15 to 2:45".
  String _title() {
    if (widget.question.title case final title?) return title;
    final draft = widget.draft;
    final (:weekday, :row) = widget.question.cells.first;
    final last = draft.at(weekday, row)?.last ?? row;
    return '${shortNameOfWeekday(weekday)}, '
        '${clockTime(draft.periods[row].startMinute)} to '
        '${clockTime(draft.periods[last].endMinute)}';
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_title(), style: AppTextStyles.row),
              ),
              const SizedBox(height: 4),
              Text(
                _hasHint
                    ? 'Tap a class or a free place in the grid to change it.'
                    : question.text,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.greySoft,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: AppButton.outlined(
                question.yes,
                height: 48,
                onPressed: widget.onYes,
              ),
            ),
            if (question.second != SecondButton.none)
              Expanded(
                child: AppButton.outlined(
                  question.no,
                  height: 48,
                  onPressed: _second,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
