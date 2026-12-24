import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';

/// Something to press, for touch, keyboard and screen readers. No ripple.
class TapTarget extends StatefulWidget {
  const TapTarget({
    super.key,
    required this.semanticLabel,
    required this.onActivate,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.selected,
    this.toggled,
    this.expanded,
  });

  final String semanticLabel;

  /// Runs for a tap, Enter, Space and screen readers.
  final VoidCallback onActivate;

  /// Runs instead of [onActivate] for a touch.
  final VoidCallback? onTap;

  /// For screen readers only. A touch is up to the widget around it.
  final VoidCallback? onLongPress;

  final bool? selected;

  /// For switches.
  final bool? toggled;

  /// For rows that open in place.
  final bool? expanded;
  final Widget child;

  @override
  State<TapTarget> createState() => _TapTargetState();
}

class _TapTargetState extends State<TapTarget> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: widget.selected,
      toggled: widget.toggled,
      expanded: widget.expanded,
      label: widget.semanticLabel,
      onTap: widget.onActivate,
      onLongPress: widget.onLongPress,
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onActivate();
              return null;
            },
          ),
        },
        child: CustomPaint(
          foregroundPainter: _focused ? const _FocusOutline() : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap ?? widget.onActivate,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _FocusOutline extends CustomPainter {
  const _FocusOutline();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      (Offset.zero & size).inflate(4),
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_FocusOutline oldDelegate) => false;
}
