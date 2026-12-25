import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/dates.dart';
import '../../../widgets/line_row.dart';
import '../../../widgets/text_action.dart';
import 'month_calendar.dart';

/// The last day of the semester. Opens a calendar in place.
class SemesterEndRow extends StatefulWidget {
  const SemesterEndRow({
    super.key,
    required this.ends,
    required this.likelyEnd,
    required this.onChanged,
  });

  final DateTime? ends;

  /// Where the calendar opens while nothing is set.
  final DateTime likelyEnd;

  /// Gets null for "Not sure yet".
  final ValueChanged<DateTime?> onChanged;

  @override
  State<SemesterEndRow> createState() => _SemesterEndRowState();
}

class _SemesterEndRowState extends State<SemesterEndRow> {
  bool _isOpen = false;

  void _toggle() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isOpen = !_isOpen);
    if (!_isOpen) return;
    // On small phones the calendar starts below the edge.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context);
    });
  }

  void _choose(DateTime? date) {
    setState(() => _isOpen = false);
    widget.onChanged(date);
  }

  @override
  Widget build(BuildContext context) {
    final ends = widget.ends;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LineRow(
          height: 56,
          title: 'Semester ends',
          fitTitle: true,
          trailing: ends == null
              ? 'not set'
              : '${shortWeekdayName(ends)} ${dayAndMonth(ends)}',
          color: AppColors.greyHeadline,
          trailingColor: AppColors.white,
          expanded: _isOpen,
          onTap: _toggle,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Bunk stops counting classes after this.',
            style: AppTextStyles.note.copyWith(color: AppColors.greyNote),
          ),
        ),
        if (_isOpen) ...[
          MonthCalendar(
            opensOn: ends ?? widget.likelyEnd,
            picked: ends,
            onPick: _choose,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextAction(
              'Not sure yet',
              underlined: true,
              onTap: () => _choose(null),
            ),
          ),
        ],
      ],
    );
  }
}
