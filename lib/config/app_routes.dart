import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/subject.dart';
import '../models/week_class.dart';
import '../screens/add_timetable/add_timetable_screen.dart';
import '../screens/check_timetable/check_timetable_screen.dart';
import '../screens/class_times/class_times_screen.dart';
import '../screens/dot_check/dot_check_screen.dart';
import '../screens/edit_class/edit_class_screen.dart';
import '../screens/edit_details/edit_details_screen.dart';
import '../screens/edit_subject/edit_subject_screen.dart';
import '../screens/edit_subjects/edit_subjects_screen.dart';
import '../screens/fill_week/fill_week_screen.dart';
import '../screens/keep_which/keep_which_screen.dart';
import '../screens/login/login_screen.dart';
import '../screens/new_subject/new_subject_screen.dart';
import '../screens/pick_elective/pick_elective_screen.dart';
import '../screens/pick_subject/pick_subject_screen.dart';
import '../screens/profile_more/profile_more_screen.dart';
import '../screens/reading_photo/reading_photo_screen.dart';
import '../screens/share/share_screen.dart';
import '../screens/shell/home_shell.dart';
import '../screens/shell/intro_shell.dart';
import '../screens/week/week_screen.dart';
import '../utils/photo_question.dart';
import '../widgets/app_page.dart';
import '../widgets/page_glitch.dart';
import '../widgets/route_glitch.dart';
import '../widgets/text_action.dart';

abstract final class AppRoutes {
  /// Onboarding, login, minimum attendance and adding a timetable.
  static const intro = '/intro';

  /// The four tabs. Takes the index of the one to open.
  static const home = '/home';
  static const todayTab = 0;
  static const subjectsTab = 2;
  static const profileTab = 3;

  /// Takes the name of the page to go back to as its argument.
  static const share = '/share';

  /// The timetable of this week. Takes the name of the page to go back to.
  static const week = '/week';
  static const profileMore = '/profile/more';

  /// Opened from Profile. The intro has its own copy of this page.
  static const login = '/login';

  /// The phone and the backup have different timetables.
  static const keepWhich = '/login/keep-which';

  // Reading a photo.

  /// The last page of the intro, for people who are done with it.
  static const addTimetable = '/photo';
  static const photoSignIn = '/photo/sign-in';
  static const readingPhoto = '/photo/reading';
  static const pickElective = '/photo/elective';
  static const checkTimetable = '/photo/check';

  /// Takes the [GridCell].
  static const pickSubject = '/photo/subject';

  // Entering and changing the timetable.
  static const editSubjects = '/edit/subjects';

  /// Takes the subject, or null for a new one.
  static const editSubject = '/edit/subject';

  /// Takes true if the grid comes next, or false to go back to it.
  static const classTimes = '/edit/times';
  static const fillWeek = '/edit/week';

  /// Adds a subject to the week that is being filled in.
  static const newSubject = '/edit/new-subject';

  /// Takes the [WeekClass].
  static const editClass = '/edit/class';
  static const editDetails = '/edit/details';

  /// Temporary. Open with `flutter run --route=/debug/dots`.
  static const dotCheck = '/debug/dots';

  static const initial = intro;

  static final Map<String, Widget Function(BuildContext, Object?)> _screens = {
    intro: (_, _) => const IntroShell(),
    home: (_, tab) => HomeShell(startTab: tab as int? ?? todayTab),
    share: (_, from) => ShareScreen(backTo: from as String? ?? 'Subjects'),
    week: (_, from) => WeekScreen(backTo: from as String? ?? 'Today'),
    profileMore: (_, _) => const ProfileMoreScreen(),
    login: (context, _) =>
        AppPage(child: LoginScreen(onDone: Navigator.of(context).pop)),
    keepWhich: (_, _) => const KeepWhichScreen(),
    addTimetable: (context, _) => AppPage(
      child: AddTimetableScreen(
        topLeft: TextAction(
          '< Back',
          semanticLabel: 'Back',
          alignment: Alignment.centerLeft,
          onTap: Navigator.of(context).pop,
        ),
        onTypeIn: () =>
            Navigator.of(context).pushNamed(classTimes, arguments: true),
      ),
    ),
    photoSignIn: (context, _) => AppPage(
      child: LoginScreen.forPhoto(
        onDone: Navigator.of(context).pop,
        onWithout: () =>
            Navigator.of(context)
                .pushReplacementNamed(classTimes, arguments: true),
      ),
    ),
    readingPhoto: (_, _) => const ReadingPhotoScreen(),
    pickElective: (_, _) => const PickElectiveScreen(),
    checkTimetable: (_, _) => const CheckTimetableScreen(),
    pickSubject: (_, cell) => PickSubjectScreen(cell: cell! as GridCell),
    editSubjects: (_, _) => const EditSubjectsScreen(),
    editSubject: (_, subject) =>
        EditSubjectScreen(subject: subject as Subject?),
    classTimes: (_, thenFill) =>
        ClassTimesScreen(thenFill: thenFill as bool? ?? false),
    fillWeek: (_, _) => const FillWeekScreen(),
    newSubject: (_, _) => const NewSubjectScreen(),
    editClass: (_, item) => EditClassScreen(item: item! as WeekClass),
    editDetails: (_, _) => const EditDetailsScreen(),
    if (kDebugMode) dotCheck: (_, _) => const DotCheckScreen(),
  };

  /// Where to go after a whole week was saved. [hasNew] for new subjects, which
  /// still need their hours.
  static void afterWeek(
    NavigatorState navigator, {
    required bool isSetup,
    required bool hasNew,
  }) {
    if (isSetup) {
      navigator.pushNamed(editSubjects);
    } else if (hasNew) {
      navigator.pushNamedAndRemoveUntil(editSubjects, (route) => route.isFirst);
    } else {
      // Back to the week if it was opened from there.
      navigator.popUntil(
        (route) => route.isFirst || route.settings.name == week,
      );
    }
  }

  /// Pages that the one before breaks up into.
  static const _breaksUp = {week, pickElective, checkTimetable};

  /// Other screens swap at once: the dot picture does the moving.
  static Route<void>? onGenerateRoute(RouteSettings settings) {
    final builder = _screens[settings.name];
    if (builder == null) return null;
    final still = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: _breaksUp.contains(settings.name) && !still
          ? PageGlitch.duration
          : Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, entering, covering) => RouteGlitch(
        entering: entering,
        covering: covering,
        child: Builder(
          builder: (context) => builder(context, settings.arguments),
        ),
      ),
    );
  }

  /// Opens only the first page, without also opening its parent paths.
  static List<Route<void>> onGenerateInitialRoutes(String name) => [
    onGenerateRoute(RouteSettings(name: name)) ??
        onGenerateRoute(const RouteSettings(name: initial))!,
  ];
}
