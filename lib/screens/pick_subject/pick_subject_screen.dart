import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/week_editor.dart';
import '../../utils/dates.dart';
import '../../utils/photo_question.dart';
import '../../widgets/app_button.dart';
import '../../widgets/choice_row.dart';
import '../../widgets/edit_page.dart';

/// Which subject is in one cell of the grid. For correcting a photo.
class PickSubjectScreen extends StatelessWidget {
  const PickSubjectScreen({super.key, required this.cell});

  final GridCell cell;

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<WeekEditor>();
    final navigator = Navigator.of(context);
    final (:weekday, :row) = cell;
    final draft = editor.draft;
    final item = draft.at(weekday, row)?.item;
    void put(int? id) {
      editor.put(cell, id);
      navigator.pop();
    }

    return EditPage(
      line1:
          '${shortNameOfWeekday(weekday)} at '
          '${clockTime(draft.periods[row].startMinute)},',
      line2: 'what is it?',
      rows: [
        for (final subject in editor.subjects)
          ChoiceRow(
            subject.name,
            leading: subject.code,
            isPicked: subject.id == item?.subjectId,
            onTap: () => put(subject.id),
          ),
        ChoiceRow('Nothing', isPicked: item == null, onTap: () => put(null)),
      ],
      buttons: [
        AppButton.outlined(
          'New subject',
          onPressed: () => navigator.pushNamed(AppRoutes.newSubject),
        ),
        if (item != null)
          AppButton.outlined(
            'Time, length',
            onPressed: () => navigator.pushReplacementNamed(
              AppRoutes.editClass,
              arguments: item,
            ),
          ),
      ],
    );
  }
}
