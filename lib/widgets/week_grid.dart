import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../models/period.dart';
import '../models/subject.dart';
import '../models/week_class.dart';
import '../theme/app_colors.dart';
import '../utils/dates.dart';
import '../utils/photo_question.dart';
import '../utils/week_draft.dart';
import '../utils/week_grid_frame.dart';
import 'week_grid_cell.dart';
import 'week_grid_dots.dart';

/// Sizes of the timetable grid, in logical pixels.
abstract final class GridSize {
  static const timeColumn = 42.0;
  static const row = 46.0;

  static const breakGap = 10.0;

  static List<double> rowTops(WeekDraft draft) {
    final tops = <double>[];
    var top = 0.0;
    for (var i = 0; i < draft.periods.length; i++) {
      tops.add(top);
      top += row + (draft.hasBreakAfter(i) ? breakGap : 0);
    }
    return tops;
  }
}

/// The names of the days, in line with the columns of a [WeekGrid].
class WeekGridDays extends StatelessWidget {
  const WeekGridDays({super.key, required this.dayCount, this.today});

  static const height = 24.0;

  final int dayCount;

  /// The day that stands out.
  final int? today;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: GridSize.timeColumn),
          for (var day = 1; day <= dayCount; day++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: WeekGridCell.gap),
                child: GridText(
                  shortNameOfWeekday(day),
                  color: day == today ? AppColors.white : AppColors.greyText,
                  semanticLabel: nameOfWeekday(day),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Days across and periods down. Tap a cell, hold one, or hold and drag down
/// over several.
class WeekGrid extends StatefulWidget {
  const WeekGrid({
    super.key,
    required this.draft,
    required this.chosen,
    required this.subjectOf,
    required this.onTap,
    required this.onHold,
    required this.onJoin,
    this.doubts = const {},
    this.lit = const {},
  });

  final WeekDraft draft;

  /// Its classes stand out, and it fills new cells.
  final Subject? chosen;
  final Subject Function(int id) subjectOf;
  final void Function(int weekday, int row) onTap;

  /// A long press that did not move.
  final void Function(int weekday, int row) onHold;
  final void Function(int weekday, int from, int to) onJoin;

  /// Cells with a question mark, by their first row.
  final Set<GridCell> doubts;

  /// Cells that are black on white right now.
  final Set<GridCell> lit;

  @override
  State<WeekGrid> createState() => _WeekGridState();
}

class _WeekGridState extends State<WeekGrid> {
  /// The cells under a finger that holds and drags.
  ({int weekday, int from, int to})? _drag;

  /// What the grid shows, including a class that is being dragged out.
  WeekDraft get _shown {
    final drag = _drag, chosen = widget.chosen;
    if (drag == null || chosen == null || drag.to == drag.from) {
      return widget.draft;
    }
    return widget.draft.join(drag.weekday, drag.from, drag.to, chosen.id);
  }

  int _rowAt(double y, List<double> tops) {
    var row = 0;
    for (final (i, top) in tops.indexed) {
      if (y >= top) row = i;
    }
    return row;
  }

  void _hold(Offset at, List<double> tops, double column) {
    if (at.dx < GridSize.timeColumn) return;
    HapticFeedback.lightImpact();
    final day = (at.dx - GridSize.timeColumn) ~/ column + 1;
    final row = _rowAt(at.dy, tops);
    setState(() {
      _drag = (
        weekday: day.clamp(1, widget.draft.dayCount),
        from: row,
        to: row,
      );
    });
  }

  void _move(Offset at, List<double> tops) {
    final drag = _drag;
    if (drag == null) return;
    final row = _rowAt(at.dy, tops);
    final to = row < drag.from ? drag.from : row;
    if (to == drag.to) return;
    final before = _shown;
    setState(() {
      _drag = (weekday: drag.weekday, from: drag.from, to: to);
    });
    if (!identical(before, _shown)) HapticFeedback.lightImpact();
  }

  void _release() {
    final drag = _drag;
    if (drag == null) return;
    setState(() => _drag = null);
    drag.to == drag.from
        ? widget.onHold(drag.weekday, drag.from)
        : widget.onJoin(drag.weekday, drag.from, drag.to);
  }

  @override
  Widget build(BuildContext context) {
    final draft = _shown;
    final tops = GridSize.rowTops(draft);
    return LayoutBuilder(
      builder: (context, constraints) {
        final column =
            (constraints.maxWidth - GridSize.timeColumn) / draft.dayCount;
        Rect cell(int weekday, int first, int last) => Rect.fromLTRB(
          GridSize.timeColumn + (weekday - 1) * column,
          tops[first],
          GridSize.timeColumn + weekday * column,
          tops[last] + GridSize.row,
        );
        return GestureDetector(
          excludeFromSemantics: true,
          onLongPressStart: (d) => _hold(d.localPosition, tops, column),
          onLongPressMoveUpdate: (d) => _move(d.localPosition, tops),
          onLongPressEnd: (_) => _release(),
          onLongPressCancel: () {
            if (_drag != null) setState(() => _drag = null);
          },
          child: SizedBox(
            height: tops.isEmpty ? 0 : tops.last + GridSize.row,
            child: Stack(
              children: [
                Positioned.fill(
                  child: WeekGridDots(
                    blocks: [
                      for (final p in draft.placed)
                        (
                          rect: _visible(cell(p.item.weekday, p.first, p.last)),
                          look: p.item.subjectId == widget.chosen?.id
                              ? BlockLook.solid
                              : BlockLook.outline,
                          color: p.item.subjectId == widget.chosen?.id
                              ? AppColors.white
                              : AppColors.gridBorder,
                          id: p.item,
                          phase: 0,
                        ),
                    ],
                  ),
                ),
                for (final (row, period) in draft.periods.indexed)
                  Positioned(
                    left: 0,
                    top: tops[row] + 1,
                    width: GridSize.timeColumn - 2,
                    height: GridSize.row - WeekGridCell.gap - 1,
                    child: _PeriodTimes(period),
                  ),
                for (var day = 1; day <= draft.dayCount; day++)
                  for (var row = 0; row < draft.periods.length; row++)
                    if (draft.at(day, row)?.first case final first
                        when first == null || first == row)
                      _cellAt(draft, day, row, cell),
              ],
            ),
          ),
        );
      },
    );
  }

  static Rect _visible(Rect cell) => Rect.fromLTRB(
    cell.left,
    cell.top,
    cell.right - WeekGridCell.gap,
    cell.bottom - WeekGridCell.gap,
  );

  Widget _cellAt(
    WeekDraft draft,
    int day,
    int row,
    Rect Function(int, int, int) cell,
  ) {
    final placed = draft.at(day, row);
    final other = placed == null ? draft.inTheWay(day, row) : null;
    final item = placed?.item ?? other;
    final place = (weekday: day, row: row);
    final isDoubt = widget.doubts.contains(place);
    final code = item == null ? null : widget.subjectOf(item.subjectId).code;
    return Positioned.fromRect(
      rect: cell(day, row, placed?.last ?? row),
      child: WeekGridCell(
        code: isDoubt ? '${code ?? ''} ?'.trim() : code,
        label:
            _label(draft, day, row, placed?.last ?? row, item) +
            (isDoubt ? ', to check' : ''),
        isLit: widget.lit.contains(place),
        isChosen: placed != null && item!.subjectId == widget.chosen?.id,
        isPlaced: placed != null,
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap(day, row);
        },
        onHold: item == null ? null : () => widget.onHold(day, row),
      ),
    );
  }

  String _label(WeekDraft draft, int day, int row, int last, WeekClass? item) =>
      [
        nameOfWeekday(day),
        '${clockTime(draft.periods[row].startMinute)} to '
            '${clockTime(draft.periods[last].endMinute)}',
        item == null ? 'empty' : widget.subjectOf(item.subjectId).code,
      ].join(', ');
}

/// When a period starts, and below it when it ends.
class _PeriodTimes extends StatelessWidget {
  const _PeriodTimes(this.period);

  final Period period;

  @override
  Widget build(BuildContext context) {
    final start = clockTime(period.startMinute);
    final end = clockTime(period.endMinute);
    return Semantics(
      label: '$start to $end',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridText(start, color: AppColors.greyText),
            GridText(end, color: AppColors.greyHeadline),
          ],
        ),
      ),
    );
  }
}
