import 'package:flutter/widgets.dart';

import '../../config/app_routes.dart';
import '../../config/feature_flags.dart';
import '../../widgets/app_page.dart';
import '../../widgets/page_slide.dart';
import '../add_timetable/add_timetable_screen.dart';
import '../login/login_screen.dart';
import '../minimum_attendance/minimum_attendance_screen.dart';
import '../onboarding/onboarding_screen.dart';

enum _Page { intro1, intro2, intro3, login, minimum, timetable }

/// Everything before the tabs. One picture stays alive through all of it, so
/// each page breaks up into the next while the text slides across.
class IntroShell extends StatefulWidget {
  const IntroShell({super.key});

  @override
  State<IntroShell> createState() => _IntroShellState();
}

class _IntroShellState extends State<IntroShell>
    with SingleTickerProviderStateMixin {
  static final _pages = [
    for (final page in _Page.values)
      if (page != _Page.login || FeatureFlags.login) page,
  ];

  final _picture = GlobalKey();
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late final _progress = CurvedAnimation(
    parent: _slide,
    curve: Curves.easeInOutCubic,
  );
  int _index = 0;

  /// The page sliding away, or null.
  int? _leaving;

  @override
  void initState() {
    super.initState();
    _slide.addStatusListener((status) {
      if (status.isCompleted) setState(() => _leaving = null);
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    _slide.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _leaving = still ? null : _index;
      _index = index;
    });
    if (!still) _slide.forward(from: 0);
  }

  void _next() => _goTo(_index + 1);

  void _finish() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);

  @override
  Widget build(BuildContext context) {
    final leaving = _leaving;
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_index - 1);
      },
      child: AppPage(
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final index in [?leaving, _index])
                _SlidingPage(
                  key: ValueKey(index),
                  progress: _progress,
                  forward: leaving == null || leaving < _index,
                  leaving: index == leaving,
                  child: _IntroPage(
                    page: _pages[index],
                    pictureKey: _picture,
                    onNext: _next,
                    onSkipIntro: () => _goTo(OnboardingScreen.steps),
                    onFinish: _finish,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slides [child] in, or out while [leaving].
class _SlidingPage extends StatelessWidget {
  const _SlidingPage({
    super.key,
    required this.progress,
    required this.forward,
    required this.leaving,
    required this.child,
  });

  final Animation<double> progress;
  final bool forward;
  final bool leaving;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final side = Offset(forward ? 1 : -1, 0);
    return PageSlide(
      offset: progress.drive(
        leaving
            ? Tween(begin: Offset.zero, end: -side)
            : Tween(begin: side, end: Offset.zero),
      ),
      leaving: leaving,
      // A leaving page stands still, with its slide bar full.
      child: TickerMode(
        enabled: !leaving,
        child: IgnorePointer(
          ignoring: leaving,
          child: ExcludeSemantics(excluding: leaving, child: child),
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.page,
    required this.pictureKey,
    required this.onNext,
    required this.onSkipIntro,
    required this.onFinish,
  });

  final _Page page;
  final Key pictureKey;
  final VoidCallback onNext;
  final VoidCallback onSkipIntro;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) => switch (page) {
    _Page.intro1 || _Page.intro2 || _Page.intro3 => OnboardingScreen(
      step: page.index,
      pictureKey: pictureKey,
      onNext: onNext,
      onSkipIntro: onSkipIntro,
    ),
    _Page.login => LoginScreen(pictureKey: pictureKey, onDone: onNext),
    _Page.minimum => MinimumAttendanceScreen(
      pictureKey: pictureKey,
      onDone: onNext,
    ),
    _Page.timetable => AddTimetableScreen(
      pictureKey: pictureKey,
      onDone: onFinish,
    ),
  };
}
