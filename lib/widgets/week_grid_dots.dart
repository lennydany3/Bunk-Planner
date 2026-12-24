import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../utils/dot_math.dart';
import '../utils/week_grid_frame.dart';
import 'frame_pacer.dart';
import 'pixel_image.dart';

/// One class. A block with an [id] that was not there before fills up.
typedef GridDotsBlock = ({Rect rect, bool isChosen, Object id});

/// The classes of the grid as dots, without their text.
class WeekGridDots extends StatefulWidget {
  const WeekGridDots({super.key, required this.blocks});

  final List<GridDotsBlock> blocks;

  @override
  State<WeekGridDots> createState() => _WeekGridDotsState();
}

class _WeekGridDotsState extends State<WeekGridDots> with PacedState {
  static const _fillMs = 240.0;
  static const _steadyGap = Duration(milliseconds: 82);

  final _image = PixelImage();
  Uint32List _pixels = Uint32List(0);
  CellGrid? _grid;

  /// Blocks that are filling up. Null until the next frame gives the start.
  final _filling = <Object, double?>{};

  @override
  void didUpdateWidget(WeekGridDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = {for (final b in oldWidget.blocks) b.id};
    final now = {for (final b in widget.blocks) b.id};
    _filling.removeWhere((id, _) => !now.contains(id));
    if (!still) {
      for (final b in widget.blocks) {
        if (b.isChosen && !before.contains(b.id)) _filling[b.id] = null;
      }
    }
    pacer.wake();
  }

  @override
  Duration? onFrame(double nowMs) {
    final grid = _grid;
    if (grid == null) return null;
    if (!isOnScreen) return PacedState.offScreenWait;
    if (_image.isBusy) return Duration.zero;

    final cell = grid.cellSize;
    int dots(double length) => (length / cell).round();
    drawWeekGrid(
      _pixels,
      width: grid.columns,
      height: grid.rows,
      seconds: still ? 1 : nowMs / 1000,
      blocks: [
        for (final b in widget.blocks)
          GridBlock(
            left: dots(b.rect.left),
            top: dots(b.rect.top),
            right: dots(b.rect.right),
            bottom: dots(b.rect.bottom),
            look: b.isChosen ? BlockLook.solid : BlockLook.outline,
            color: argbToPixel(
              (b.isChosen ? AppColors.white : AppColors.gridBorder).toARGB32(),
            ),
            filled: _filledPart(b.id, nowMs),
          ),
      ],
    );
    _image.show(_pixels, grid.columns, grid.rows);
    if (still || !widget.blocks.any((b) => b.isChosen)) return null;
    return _filling.isEmpty ? _steadyGap : Duration.zero;
  }

  double _filledPart(Object id, double nowMs) {
    if (!_filling.containsKey(id)) return 1;
    final part = (nowMs - (_filling[id] ??= nowMs)) / _fillMs;
    if (part < 1) return part;
    _filling.remove(id);
    return 1;
  }

  void _fit(Size size, double ratio) {
    final grid = CellGrid.fit(
      width: size.width,
      height: size.height,
      idealCell: 1.5,
      devicePixelRatio: ratio,
    );
    if (grid == _grid) return;
    _grid = grid;
    _pixels = Uint32List(grid.columns * grid.rows);
    pacer.wake();
  }

  @override
  void dispose() {
    _image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            if (size.isEmpty) return const SizedBox.shrink();
            _fit(size, ratio);
            return CustomPaint(
              size: size,
              painter: PixelImagePainter(_image, _grid!.cellSize),
            );
          },
        ),
      ),
    );
  }
}
