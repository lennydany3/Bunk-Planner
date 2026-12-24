import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../../models/period.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/dates.dart';
import '../../../utils/dot_math.dart';
import '../../../widgets/frame_pacer.dart';
import '../../../widgets/pixel_image.dart';

/// The day drawn to scale, one block per class. The chosen one is solid.
class DayBlocks extends StatefulWidget {
  const DayBlocks({
    super.key,
    required this.periods,
    required this.chosen,
    required this.onChoose,
  });

  final List<Period> periods;
  final int chosen;
  final ValueChanged<int> onChoose;

  @override
  State<DayBlocks> createState() => _DayBlocksState();
}

class _DayBlocksState extends State<DayBlocks> with PacedState {
  static const _height = 60.0;
  static const _steadyGap = Duration(milliseconds: 82);

  final _image = PixelImage();
  Uint32List _pixels = Uint32List(0);
  CellGrid? _grid;

  int get _start => widget.periods.first.startMinute;
  int get _length => widget.periods.last.endMinute - _start;

  @override
  void didUpdateWidget(DayBlocks oldWidget) {
    super.didUpdateWidget(oldWidget);
    pacer.wake();
  }

  @override
  Duration? onFrame(double nowMs) {
    final grid = _grid;
    if (grid == null) return null;
    if (!isOnScreen) return PacedState.offScreenWait;
    if (_image.isBusy) return Duration.zero;
    _draw(grid, still ? 1 : nowMs / 1000);
    _image.show(_pixels, grid.columns, grid.rows);
    return still ? null : _steadyGap;
  }

  void _draw(CellGrid grid, double seconds) {
    final white = argbToPixel(AppColors.white.toARGB32());
    _pixels.fillRange(0, _pixels.length, blackPixel);
    for (final (i, period) in widget.periods.indexed) {
      int column(double minute) =>
          ((minute - _start) / _length * grid.columns).round();
      final from = column(period.startMinute + 1.5);
      final to = math.min(column(period.endMinute - 1.5), grid.columns);
      for (var x = from; x < to; x++) {
        final wave = 0.5 + 0.5 * math.sin(x * 0.12 - seconds * 2);
        for (var y = 0; y < grid.rows; y++) {
          final light = i == widget.chosen
              ? 1.0
              : 0.35 + 0.5 * wave * y / grid.rows;
          if (light > bayerFractions[bayerIndex(x, y)]) {
            _pixels[y * grid.columns + x] = white;
          }
        }
      }
    }
  }

  void _tap(double x, double width) {
    final minute = _start + x / width * _length;
    double distance(Period p) =>
        ((p.startMinute + p.endMinute) / 2 - minute).abs() - p.length / 2;
    var nearest = 0;
    for (final (i, p) in widget.periods.indexed) {
      if (distance(p) < distance(widget.periods[nearest])) nearest = i;
    }
    widget.onChoose(nearest);
  }

  @override
  void dispose() {
    _image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final grid = CellGrid.fit(
          width: width,
          height: _height,
          idealCell: 1.5,
          devicePixelRatio: ratio,
        );
        if (grid != _grid) {
          _grid = grid;
          _pixels = Uint32List(grid.columns * grid.rows);
          pacer.wake();
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (details) => _tap(details.localPosition.dx, width),
          child: SizedBox(
            height: _height + 26,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _height,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: PixelImagePainter(_image, grid.cellSize),
                    ),
                  ),
                ),
                for (final (i, p) in widget.periods.indexed)
                  Positioned(
                    left: (p.startMinute - _start) / _length * width,
                    width: p.length / _length * width,
                    top: 0,
                    bottom: 0,
                    child: _BlockLabel(
                      number: i + 1,
                      period: p,
                      isChosen: i == widget.chosen,
                      onTap: () => widget.onChoose(i),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The number under a block. Touches go to the whole strip, so that narrow
/// blocks are easy to hit too.
class _BlockLabel extends StatelessWidget {
  const _BlockLabel({
    required this.number,
    required this.period,
    required this.isChosen,
    required this.onTap,
  });

  final int number;
  final Period period;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: isChosen,
      label:
          'Class $number, ${clockTime(period.startMinute)} to '
          '${clockTime(period.endMinute)}',
      onTap: onTap,
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          height: 18,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$number',
              style: AppTextStyles.grid.copyWith(
                color: isChosen ? AppColors.white : AppColors.greyText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
