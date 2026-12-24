import 'package:flutter/widgets.dart';

import '../screens/foundation_check/foundation_check_screen.dart';

abstract final class AppRoutes {
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const minimumAttendance = '/minimum-attendance';
  static const addTimetable = '/add-timetable';

  /// The four tabs live in one shell.
  static const home = '/home';
  static const share = '/share';
  static const profileMore = '/profile/more';

  /// Temporary. Removed when the real screens arrive.
  static const foundationCheck = '/debug/foundation';

  static const initial = foundationCheck;

  static final Map<String, WidgetBuilder> _screens = {
    foundationCheck: (_) => const FoundationCheckScreen(),
  };

  /// Screens swap at once: the dot picture does the moving, not the page.
  static Route<void>? onGenerateRoute(RouteSettings settings) {
    final builder = _screens[settings.name];
    if (builder == null) return null;
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, _, _) => builder(context),
    );
  }

  /// Opens only [initial], without also opening its parent paths.
  static List<Route<void>> onGenerateInitialRoutes(String name) => [
    onGenerateRoute(RouteSettings(name: name)) ??
        onGenerateRoute(const RouteSettings(name: initial))!,
  ];
}
