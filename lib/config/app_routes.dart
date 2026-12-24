import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/class_slot.dart';
import '../models/subject.dart';
import '../screens/dot_check/dot_check_screen.dart';
import '../screens/edit_class/edit_class_screen.dart';
import '../screens/edit_day/edit_day_screen.dart';
import '../screens/edit_details/edit_details_screen.dart';
import '../screens/edit_subject/edit_subject_screen.dart';
import '../screens/edit_subjects/edit_subjects_screen.dart';
import '../screens/edit_week/edit_week_screen.dart';
import '../screens/login/login_screen.dart';
import '../screens/profile_more/profile_more_screen.dart';
import '../screens/share/share_screen.dart';
import '../screens/shell/home_shell.dart';
import '../screens/shell/intro_shell.dart';
import '../widgets/app_page.dart';

abstract final class AppRoutes {
  /// Onboarding, login, minimum attendance and adding a timetable.
  static const intro = '/intro';

  /// The four tabs.
  static const home = '/home';

  /// Takes the name of the page to go back to as its argument.
  static const share = '/share';
  static const profileMore = '/profile/more';

  /// Opened from Profile. The intro has its own copy of this page.
  static const login = '/login';

  // Entering and changing the timetable.
  static const editSubjects = '/edit/subjects';

  /// Takes the subject, or null for a new one.
  static const editSubject = '/edit/subject';
  static const editWeek = '/edit/week';

  /// Takes the weekday, where 1 is Monday.
  static const editDay = '/edit/day';

  /// Takes `({int weekday, ClassSlot? slot})`.
  static const editClass = '/edit/class';
  static const editDetails = '/edit/details';

  /// Temporary. Open with `flutter run --route=/debug/dots`.
  static const dotCheck = '/debug/dots';

  static const initial = intro;

  static final Map<String, Widget Function(BuildContext, Object?)> _screens = {
    intro: (_, _) => const IntroShell(),
    home: (_, _) => const HomeShell(),
    share: (_, from) => ShareScreen(backTo: from as String? ?? 'Subjects'),
    profileMore: (_, _) => const ProfileMoreScreen(),
    login: (context, _) =>
        AppPage(child: LoginScreen(onDone: Navigator.of(context).pop)),
    editSubjects: (_, _) => const EditSubjectsScreen(),
    editSubject: (_, subject) =>
        EditSubjectScreen(subject: subject as Subject?),
    editWeek: (_, _) => const EditWeekScreen(),
    editDay: (_, weekday) => EditDayScreen(weekday: weekday! as int),
    editClass: (_, arguments) {
      final (:weekday, :slot) = arguments! as ({int weekday, ClassSlot? slot});
      return EditClassScreen(weekday: weekday, slot: slot);
    },
    editDetails: (_, _) => const EditDetailsScreen(),
    if (kDebugMode) dotCheck: (_, _) => const DotCheckScreen(),
  };

  /// Screens swap at once: the dot picture does the moving, not the page.
  static Route<void>? onGenerateRoute(RouteSettings settings) {
    final builder = _screens[settings.name];
    if (builder == null) return null;
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, _, _) => builder(context, settings.arguments),
    );
  }

  /// Opens only the first page, without also opening its parent paths.
  static List<Route<void>> onGenerateInitialRoutes(String name) => [
    onGenerateRoute(RouteSettings(name: name)) ??
        onGenerateRoute(const RouteSettings(name: initial))!,
  ];
}
