import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/dot_tone.dart';
import '../utils/dot_math.dart';
import '../utils/tab_bar_frame.dart';
import 'frame_pacer.dart';
import 'tap_target.dart';

const _labels = ['Today', 'Days off', 'Subjects', 'Profile'];

final _icons = [
  for (final icon in [todayIcon, daysOffIcon, subjectsIcon, profileIcon])
    iconRuns(icon),
];

/// The four tabs. The open one sits on a block that breaks up, flies across
/// and rebuilds when another is picked.
class PixelTabBar extends StatefulWidget {
  const PixelTabBar({
    super.key,
    required this.index,
    required this.tone,
    required this.onChanged,
  });

  static const height = 72.0;

  final int index;
  final DotTone tone;
  final ValueChanged<int> onChanged;

  @override
  State<PixelTabBar> createState() => _PixelTabBarState();
}

class _PixelTabBarState extends State<PixelTabBar> with PacedState {
  static const _steadyGap = Duration(milliseconds: 90);

  final _frame = _TabFrame();
  bool _moving = false;
  double? _moveStart;

  @override
  void initState() {
    super.initState();
    _frame.from = widget.index;
  }

  @override
  void didUpdateWidget(PixelTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _frame.from = oldWidget.index;
      _moving = !still;
      _moveStart = null;
      _frame.progress = still ? 1 : 0;
    }
    pacer.wake();
  }

  @override
  Duration? onFrame(double nowMs) {
    if (!isOnScreen) return PacedState.offScreenWait;
    if (still) _moving = false;
    var since = double.infinity;
    if (_moving) {
      since = nowMs - (_moveStart ??= nowMs);
      if (since >= tabHopDelayMs + tabHopMs) _moving = false;
    }
    _frame.show(
      nowMs: still ? 0 : nowMs,
      progress: math.min(1, since / tabChangeMs),
      lift: _moving ? tabHopCells(since - tabHopDelayMs) : 0,
    );
    if (still) return null;
    return _moving ? Duration.zero : _steadyGap;
  }

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: PixelTabBar.height,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _TabBarPainter(
            frame: _frame,
            index: widget.index,
            color: widget.tone.color,
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          ),
          child: Row(
            children: [
              for (final (i, label) in _labels.indexed)
                Expanded(
                  child: TapTarget(
                    semanticLabel: label,
                    selected: i == widget.index,
                    onActivate: () => widget.onChanged(i),
                    child: _TabLabel(
                      label,
                      selected: i == widget.index,
                      still: still,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel(this.text, {required this.selected, required this.still});

  final String text;
  final bool selected;
  final bool still;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 48, 2, 0),
      child: Align(
        alignment: Alignment.topCenter,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedDefaultTextStyle(
            // Waits 150 ms so the block is there first, then takes 200 ms.
            duration: still ? Duration.zero : const Duration(milliseconds: 350),
            curve: const Interval(150 / 350, 1),
            style: AppTextStyles.tabLabel.copyWith(
              color: selected ? AppColors.black : AppColors.greyText,
            ),
            child: Text(text, maxLines: 1),
          ),
        ),
      ),
    );
  }
}

class _TabFrame extends ChangeNotifier {
  int from = 0;
  double nowMs = 0;
  double progress = 1;
  int lift = 0;

  void show({
    required double nowMs,
    required double progress,
    required int lift,
  }) {
    this.nowMs = nowMs;
    this.progress = progress;
    this.lift = lift;
    notifyListeners();
  }
}

class _TabBarPainter extends CustomPainter {
  _TabBarPainter({
    required this.frame,
    required this.index,
    required this.color,
    required this.devicePixelRatio,
  }) : super(repaint: frame);

  static const _iconRow = 7;

  final _TabFrame frame;
  final int index;
  final Color color;
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = CellGrid.fit(
      width: size.width,
      height: size.height,
      idealCell: 2,
      devicePixelRatio: devicePixelRatio,
    );
    final cell = grid.cellSize;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = color;
    void draw(CellRect r, [int dx = 0, int dy = 0]) => canvas.drawRect(
      Rect.fromLTWH(
        (r.x + dx) * cell,
        (r.y + dy) * cell,
        r.width * cell,
        r.height * cell,
      ),
      paint,
    );

    canvas.clipRect(Offset.zero & size);
    tabBlockCells(
      columns: grid.columns,
      rows: grid.rows,
      tabs: _icons.length,
      from: frame.from,
      to: index,
      progress: frame.progress,
      nowMs: frame.nowMs,
    ).forEach(draw);

    final tabWidth = grid.columns / _icons.length;
    for (final (i, runs) in _icons.indexed) {
      final active = i == index;
      paint.color = active && frame.progress > 0.45
          ? AppColors.black
          : AppColors.greyText;
      final column = tabIconColumn(i, tabWidth);
      final row = _iconRow - (active ? frame.lift : 0);
      for (final run in runs) {
        draw(run, column, row);
      }
    }
  }

  @override
  bool shouldRepaint(_TabBarPainter oldDelegate) =>
      oldDelegate.index != index ||
      oldDelegate.color != color ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}
