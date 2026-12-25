import 'package:flutter/widgets.dart';

import '../../utils/splash_frame.dart';
import 'widgets/splash_painter.dart';

/// Plays the logo once over [child] when the app opens. The first page is
/// already there behind it, so opening takes no longer than the animation.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.child});

  final Widget child;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: splashMs),
  );
  bool _isDone = false;

  @override
  void initState() {
    super.initState();
    _progress
      ..addStatusListener((status) {
        if (status.isCompleted) setState(() => _isDone = true);
      })
      ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.stop();
      _isDone = true;
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_isDone)
          // Nobody can tap what they do not see yet.
          AbsorbPointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(painter: SplashPainter(_progress)),
              ),
            ),
          ),
      ],
    );
  }
}
