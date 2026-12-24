import 'package:flutter/widgets.dart';

import 'page_glitch.dart';

/// Plays the [PageGlitch] between two routes. Goes around every route, because
/// the one below has to break up as well. Routes that open at once do not
/// change.
class RouteGlitch extends StatefulWidget {
  const RouteGlitch({
    super.key,
    required this.entering,
    required this.covering,
    required this.child,
  });

  /// Runs while this route opens.
  final Animation<double> entering;

  /// Runs while another route opens on top of it.
  final Animation<double> covering;
  final Widget child;

  @override
  State<RouteGlitch> createState() => _RouteGlitchState();
}

class _RouteGlitchState extends State<RouteGlitch> {
  bool _isEntering = false;
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    _listen(widget);
    _read();
  }

  @override
  void didUpdateWidget(RouteGlitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entering == widget.entering &&
        oldWidget.covering == widget.covering) {
      return;
    }
    _stopListening(oldWidget);
    _listen(widget);
    _read();
  }

  void _listen(RouteGlitch to) {
    to.entering.addStatusListener(_statusChanged);
    to.covering.addStatusListener(_statusChanged);
  }

  void _stopListening(RouteGlitch to) {
    to.entering.removeStatusListener(_statusChanged);
    to.covering.removeStatusListener(_statusChanged);
  }

  void _read() {
    _isEntering = widget.entering.status == AnimationStatus.forward;
    _isLeaving = widget.covering.status == AnimationStatus.forward;
  }

  void _statusChanged(AnimationStatus _) => setState(_read);

  @override
  void dispose() {
    _stopListening(widget);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageGlitch(
    progress: _isLeaving ? widget.covering : widget.entering,
    changing: _isEntering || _isLeaving,
    leaving: _isLeaving,
    betweenRoutes: true,
    child: widget.child,
  );
}
