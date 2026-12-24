import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../providers/attendance_provider.dart';
import '../../../utils/week_view.dart';
import 'week_table_body.dart';

/// The classes of the week to scale: twice as long is twice as tall. Scrolls
/// when the day does not fit.
class WeekTable extends StatefulWidget {
  const WeekTable({
    super.key,
    required this.week,
    required this.chosen,
    required this.onChoose,
    this.below,
  });

  final List<WeekBlock> week;
  final WeekBlock? chosen;
  final ValueChanged<WeekBlock> onChoose;

  /// Scrolls along under the classes.
  final Widget? below;

  @override
  State<WeekTable> createState() => _WeekTableState();
}

class _WeekTableState extends State<WeekTable> {
  /// So that every class can be tapped.
  static const _smallest = 44.0;

  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  /// Opens with the chosen class in view.
  ScrollController _scrollTo(WeekScale scale, double height) {
    final chosen = widget.chosen;
    final top = chosen == null ? 0.0 : scale.y(chosen.startMinute) - _smallest;
    return ScrollController(
      initialScrollOffset: top.clamp(0, math.max(0, scale.height - height)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final periods = attendance.savedWeek.periods;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = WeekScale.fit(
          blocks: widget.week,
          periods: periods,
          height: constraints.maxHeight,
          smallest: _smallest,
        );
        return SingleChildScrollView(
          controller: _scroll ??= _scrollTo(scale, constraints.maxHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: constraints.maxWidth,
                height: scale.height,
                child: WeekTableBody(
                  scale: scale,
                  week: widget.week,
                  chosen: widget.chosen,
                  onChoose: widget.onChoose,
                ),
              ),
              ?widget.below,
            ],
          ),
        );
      },
    );
  }
}
