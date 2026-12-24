import 'package:bunk_planner/config/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// One picture per design PNG, with the same name. Animations stand still.
void main() {
  testWidgets('intro pages', (tester) async {
    await startApp(tester);
    await expectGolden(tester, '01_onboarding_1');
    await slide(tester, 'Slide to continue');
    await expectGolden(tester, '02_onboarding_2');
    await slide(tester, 'Slide to continue');
    await expectGolden(tester, '03_onboarding_3');
    await slide(tester, 'Slide to start');
    await expectGolden(tester, '04_login');
    await tapText(tester, 'Continue without account');
    await expectGolden(tester, '05_minimum_attendance');
    await tapText(tester, 'Continue');
    await expectGolden(tester, '06_add_timetable');
  });

  testWidgets('today', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    await expectGolden(tester, '07_today_skip');
    await tapText(tester, 'Maths');
    await expectGolden(tester, '08_today_last_one');
    await tapText(tester, 'OS');
    await expectGolden(tester, '09_today_go');
  });

  testWidgets('days off, subjects and profile', (tester) async {
    await startApp(tester, route: AppRoutes.home);
    await tapText(tester, 'Days off');
    await tapText(tester, 'Thursday');
    await expectGolden(tester, '10_days_off_safe');
    await tapText(tester, 'Friday');
    await expectGolden(tester, '11_days_off_too_many');
    await tapText(tester, 'Subjects');
    await expectGolden(tester, '12_subjects');
    await tapText(tester, 'Profile');
    await expectGolden(tester, '14_profile');
  });

  testWidgets('share', (tester) async {
    await startApp(tester, route: AppRoutes.share);
    await run(tester, 900);
    await expectGolden(tester, '13_share_qr');
  });

  testWidgets('profile, more', (tester) async {
    await startApp(tester, route: AppRoutes.profileMore, signedIn: true);
    await expectGolden(tester, '16_profile_more');
  });

  // These have no design PNG. They keep the approved layouts as they are.
  testWidgets('entering a timetable', (tester) async {
    await startApp(tester, route: AppRoutes.editSubjects);
    await expectGolden(tester, '20_edit_subjects');
    await tapText(tester, 'DBMS');
    await expectGolden(tester, '21_edit_subject');
    await tapText(tester, '< Back');
    await tapText(tester, 'Continue');
    await expectGolden(tester, '22_edit_week');
    await tapText(tester, 'Tuesday');
    await expectGolden(tester, '23_edit_day');
    await tapText(tester, 'Maths');
    await expectGolden(tester, '24_edit_class');
    await tapText(tester, '< Back');
    await tapText(tester, 'Done');
    await tapText(tester, 'Continue');
    await expectGolden(tester, '25_edit_details');
  });

  testWidgets('empty states', (tester) async {
    await startApp(tester, route: AppRoutes.home, empty: true);
    await expectGolden(tester, '26_no_subjects');
    await startApp(tester, route: AppRoutes.share); // Drops the first app.
    await startApp(tester, route: AppRoutes.home);
    await tapText(tester, 'Class cancelled');
    await expectGolden(tester, '27_cancelled');
    await tapText(tester, 'Holiday today');
    await expectGolden(tester, '28_holiday');
  });
}
