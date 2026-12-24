import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../models/week_class.dart';
import '../../../providers/week_editor.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/photo_question.dart';
import '../../../widgets/other_times.dart';
import '../../../widgets/week_grid.dart';
import 'blinking.dart';
import 'question_box.dart';

/// The grid with one question at a time below it. When there is little height,
/// only the grid scrolls.
class CheckBody extends StatefulWidget {
  const CheckBody({
    super.key,
    required this.onTap,
    required this.onEdit,
    required this.onPick,
    required this.onChangeTimes,
  });

  final void Function(int weekday, int row) onTap;
  final ValueChanged<WeekClass> onEdit;
  final ValueChanged<GridCell> onPick;
  final VoidCallback onChangeTimes;

  @override
  State<CheckBody> createState() => _CheckBodyState();
}

class _CheckBodyState extends State<CheckBody> {
  final _scroll = ScrollController();
  GridCell? _shown;

  /// Brings the cell of the question into view.
  void _scrollTo(GridCell? cell) {
    if (cell == _shown) return;
    _shown = cell;
    if (cell == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final tops = GridSize.rowTops(context.read<WeekEditor>().draft);
      if (cell.row >= tops.length) return;
      final position = _scroll.position;
      final to = tops[cell.row] - GridSize.row;
      position.jumpTo(to.clamp(0, position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<WeekEditor>();
    final draft = editor.draft;
    final questions = editor.questions;
    final question = questions.firstOrNull;
    final doubts = {
      for (final q in questions)
        if (q.about == AskAbout.cell || q.about == AskAbout.clash)
          q.cells.first,
    };
    // Other questions light up the classes they are about.
    final current = {
      ...?question?.cells,
      if (question?.subjectId case final id?)
        for (final p in draft.placed)
          if (p.item.subjectId == id && question!.cells.isEmpty)
            (weekday: p.item.weekday, row: p.first),
    };
    _scrollTo(question?.cells.firstOrNull);
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WeekGridDays(dayCount: draft.dayCount),
          Flexible(
            child: SingleChildScrollView(
              controller: _scroll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Blinking(
                    isOn: doubts.isNotEmpty || current.isNotEmpty,
                    builder: (context, isLit) => WeekGrid(
                      draft: draft,
                      chosen: null,
                      doubts: doubts,
                      lit: isLit ? {...doubts, ...current} : const {},
                      subjectOf: editor.subject,
                      onTap: widget.onTap,
                      onHold: widget.onTap,
                      onJoin: (weekday, from, _) => widget.onTap(weekday, from),
                    ),
                  ),
                  OtherTimes(
                    classes: draft.atOtherTimes,
                    subjectOf: editor.subject,
                    onTap: widget.onEdit,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.6),
            child: SingleChildScrollView(
              child: question == null
                  ? Text(
                      'Compare it with your timetable. Tap a class to change '
                      'it.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.greySoft,
                      ),
                    )
                  : QuestionBox(
                      key: ValueKey((
                        question.about,
                        question.text,
                        question.cells.firstOrNull,
                      )),
                      question: question,
                      draft: draft,
                      onYes: () => editor.accept(question),
                      onAnswer: () => editor.decline(question),
                      onPick: widget.onPick,
                      onChangeTimes: widget.onChangeTimes,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
