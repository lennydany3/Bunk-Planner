import 'package:material_ui/material_ui.dart';

import 'config/app_constants.dart';
import 'screens/shared_timetable/shared_timetable_screen.dart';
import 'theme/app_theme.dart';
import 'utils/timetable_link.dart';

/// The website for shared timetables. It has no database, no sign-in and no
/// attendance: `flutter build web -t lib/main_share.dart`.
void main() {
  final timetable = decodeTimetable(Uri.base.fragment);
  runApp(
    MaterialApp(
      title: '${AppConstants.appName} timetable',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.data,
      // Without a navigator, which would replace the timetable in the address.
      builder: (_, _) => SharedTimetableScreen(
        timetable: timetable,
        today: DateTime.now().weekday,
      ),
    ),
  );
}
