import 'package:flutter/widgets.dart';

import '../../config/app_routes.dart';
import '../../config/feature_flags.dart';
import '../../widgets/app_page.dart';
import '../../widgets/page_glitch.dart';
import '../add_timetable/add_timetable_screen.dart';
import '../allow_notifications/allow_notifications_screen.dart';
import '../login/login_screen.dart';
import '../minimum_attendance/minimum_attendance_screen.dart';
import '../onboarding/onboarding_screen.dart';

enum _Page { intro1, intro2, intro3, notifications, login, minimum, timetable }

/// Everything before the tabs. One picture stays alive through all of it, so
/// each page breaks up into the next, text and picture together.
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
  late final _change = AnimationController(
    vsync: this,
    duration: PageGlitch.duration,
    value: 1,
  );
  int _index = 0;

  /// The page breaking up, or null.
  int? _leaving;

  @override
  void initState() {
    super.initState();
    _change.addStatusListener((status) {
      if (status.isCompleted) setState(() => _leaving = null);
    });
  }

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _leaving = still ? null : _index;
      _index = index;
    });
    if (!still) _change.forward(from: 0);
  }

  void _next() => _goTo(_index + 1);

  void _typeIn() =>
      Navigator.of(context).pushNamed(AppRoutes.classTimes, arguments: true);

  @override
  Widget build(BuildContext context) {
    final leaving = _leaving;
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_index - 1);
      },
      child: AppPage(
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final index in [?leaving, _index])
              PageGlitch(
                key: ValueKey(index),
                progress: _change,
                changing: leaving != null,
                leaving: index == leaving,
                child: _LeavingPage(
                  isLeaving: index == leaving,
                  child: _IntroPage(
                    page: _pages[index],
                    pictureKey: _picture,
                    onNext: _next,
                    onSkipIntro: () => _goTo(OnboardingScreen.steps),
                    onTypeIn: _typeIn,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A page that leaves stands still, with its slide bar full, and cannot be
/// touched.
class _LeavingPage extends StatelessWidget {
  const _LeavingPage({required this.isLeaving, required this.child});

  final bool isLeaving;
  final Widget child;

  @override
  Widget build(BuildContext context) => TickerMode(
    enabled: !isLeaving,
    child: IgnorePointer(
      ignoring: isLeaving,
      child: ExcludeSemantics(excluding: isLeaving, child: child),
    ),
  );
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.page,
    required this.pictureKey,
    required this.onNext,
    required this.onSkipIntro,
    required this.onTypeIn,
  });

  final _Page page;
  final Key pictureKey;
  final VoidCallback onNext;
  final VoidCallback onSkipIntro;
  final VoidCallback onTypeIn;

  @override
  Widget build(BuildContext context) => switch (page) {
    _Page.intro1 || _Page.intro2 || _Page.intro3 => OnboardingScreen(
      step: page.index,
      pictureKey: pictureKey,
      onNext: onNext,
      onSkipIntro: onSkipIntro,
    ),
    _Page.notifications => AllowNotificationsScreen(
      pictureKey: pictureKey,
      onDone: onNext,
    ),
    _Page.login => LoginScreen(pictureKey: pictureKey, onDone: onNext),
    _Page.minimum => MinimumAttendanceScreen(
      pictureKey: pictureKey,
      onDone: onNext,
    ),
    _Page.timetable => AddTimetableScreen(
      pictureKey: pictureKey,
      onTypeIn: onTypeIn,
    ),
  };
}
