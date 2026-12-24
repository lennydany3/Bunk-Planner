import 'package:flutter/widgets.dart';

import '../../config/app_routes.dart';
import '../../config/feature_flags.dart';
import '../../widgets/app_page.dart';
import '../add_timetable/add_timetable_screen.dart';
import '../login/login_screen.dart';
import '../minimum_attendance/minimum_attendance_screen.dart';
import '../onboarding/onboarding_screen.dart';

enum _Page { intro1, intro2, intro3, login, minimum, timetable }

/// Everything before the tabs. One picture stays alive through all of it, so
/// each page breaks up into the next.
class IntroShell extends StatefulWidget {
  const IntroShell({super.key});

  @override
  State<IntroShell> createState() => _IntroShellState();
}

class _IntroShellState extends State<IntroShell> {
  static final _pages = [
    for (final page in _Page.values)
      if (page != _Page.login || FeatureFlags.login) page,
  ];

  final _picture = GlobalKey();
  int _index = 0;

  void _next() => setState(() => _index++);

  void _skipIntro() => setState(() => _index = OnboardingScreen.steps);

  void _finish() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);

  @override
  Widget build(BuildContext context) {
    final page = _pages[_index];
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index--);
      },
      child: AppPage(
        child: switch (page) {
          _Page.intro1 || _Page.intro2 || _Page.intro3 => OnboardingScreen(
            step: page.index,
            pictureKey: _picture,
            onNext: _next,
            onSkipIntro: _skipIntro,
          ),
          _Page.login => LoginScreen(pictureKey: _picture, onDone: _next),
          _Page.minimum => MinimumAttendanceScreen(
            pictureKey: _picture,
            onDone: _next,
          ),
          _Page.timetable => AddTimetableScreen(
            pictureKey: _picture,
            onDone: _finish,
          ),
        },
      ),
    );
  }
}
