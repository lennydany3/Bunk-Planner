import 'package:flutter/widgets.dart';

/// Builds again twice a second and a half, on and off. Always on when motion
/// is reduced.
class Blinking extends StatefulWidget {
  const Blinking({super.key, required this.isOn, required this.builder});

  /// Off when there is nothing to blink.
  final bool isOn;
  final Widget Function(BuildContext context, bool isLit) builder;

  @override
  State<Blinking> createState() => _BlinkingState();
}

class _BlinkingState extends State<Blinking>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..addListener(_tick);
  bool _isLit = true;

  void _tick() {
    // Lit for longer, so the text is easy to read.
    final isLit = _time.value < 0.7;
    if (isLit != _isLit) setState(() => _isLit = isLit);
  }

  void _update() {
    if (widget.isOn && !MediaQuery.disableAnimationsOf(context)) {
      if (!_time.isAnimating) _time.repeat();
    } else {
      _time.stop();
      _isLit = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(Blinking oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: widget.builder(context, _isLit));
}
