import 'dart:async';

import 'package:bunk_planner/config/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_cloud.dart';
import '../support/fake_photos.dart';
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
    await expectGolden(tester, 'own_allow_notifications');
    await tapText(tester, 'Not now');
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
    await tapText(tester, 'Wednesday');
    await expectGolden(tester, 'own_days_off_below');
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
    await startApp(
      tester,
      route: AppRoutes.profileMore,
      signedIn: true,
      clock: () => DateTime(2026, 3, 24, 9, 12),
    );
    await expectGolden(tester, '16_profile_more');
  });

  testWidgets('phase 6 grid', (tester) async {
    await startApp(tester, route: AppRoutes.fillWeek, withDesignWeek: true);
    await expectGolden(tester, '20_fill_week');
    await startApp(tester, route: AppRoutes.classTimes, withDesignWeek: true);
    // The design has the five rows with class 6 chosen.
    await tapBlock(tester, RegExp('^Class 6,'));
    await tapText(tester, 'Change all classes');
    await expectGolden(tester, '21_class_times');
  });

  testWidgets('phase 6 week', (tester) async {
    var now = DateTime(2026, 3, 24, 9);
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      withDesignWeek: true,
      clock: () => now,
    );
    attendance.skip(attendance.today[2]);
    now = DateTime(2026, 3, 25, 10, 3);
    attendance.refresh();
    // The hours that leave the skips of the design.
    const hours = {
      ...{'CN': (32, 40), 'DM': (31, 40), 'ML': (30, 40), 'FLA': (33, 41)},
      ...{'PE': (30, 40), 'OE': (32, 40), 'IAF': (31, 40), 'CC': (31, 40)},
      'LIB': (31, 40),
    };
    for (final subject in [...attendance.subjects]) {
      final (attended, held) = hours[subject.code]!;
      attendance.saveSubject(
        old: subject,
        name: subject.name,
        attended: attended,
        held: held,
      );
    }
    await run(tester, 100);
    await tapText(tester, 'Week');
    await expectGolden(tester, '22_week');
  });

  testWidgets('photo', (tester) async {
    final photos = FakePhotos();
    final picture = await tester.runAsync(samplePicture);
    if (picture != null) photos.picture = picture;
    final answer = Completer<void>();
    final reader = FakeReader()..wait = answer.future;
    await startApp(
      tester,
      route: AppRoutes.addTimetable,
      empty: true,
      signedIn: true,
      photos: photos,
      reader: reader,
    );
    await expectGolden(tester, 'own_add_photo');
    await tapText(tester, 'Upload timetable photo');
    await tapText(tester, 'Gallery');
    // The photo is not in the repo.
    if (picture != null) await expectGolden(tester, '17_reading_photo');
    answer.complete();
    await run(tester, 300);
    await tapText(tester, 'Wearable Technology');
    await tapText(tester, 'Continue');
    await tapText(tester, 'Artificial Neural Networks');
    await expectGolden(tester, '18_pick_elective');
    await tapText(tester, 'Continue');
    await run(tester, 300);
    await tapText(tester, 'Yes, Monday');
    await expectGolden(tester, '19_check_timetable');
    await tapText(tester, 'Change it');
    await expectGolden(tester, 'own_pick_subject');
  });

  testWidgets('two timetables', (tester) async {
    await startApp(tester, route: AppRoutes.login, cloud: otherBackup());
    await tapText(tester, 'Continue with Google');
    await run(tester, 600);
    await expectGolden(tester, 'own_keep_which');
    await tapText(tester, 'Google backup');
    await expectGolden(tester, 'own_keep_which_picked');
    await startApp(tester, route: AppRoutes.profileMore, signedIn: true);
    await tapText(tester, 'Delete data');
    await expectGolden(tester, 'own_delete_signed_in');
  });

  // These have no design PNG. They keep the approved layouts as they are.
  testWidgets('entering a timetable', (tester) async {
    await startApp(tester, route: AppRoutes.editSubjects, introDone: true);
    await expectGolden(tester, 'own_edit_subjects');
    await tapText(tester, 'DBMS');
    await expectGolden(tester, 'own_edit_subject');
    await tapText(tester, '< Back');
    await tapText(tester, 'Timetable');
    await tester.longPress(find.bySemanticsLabel(RegExp('Tuesday.*Maths')));
    await run(tester, 200);
    await expectGolden(tester, 'own_edit_class');
    await startApp(tester, route: AppRoutes.newSubject);
    await expectGolden(tester, 'own_new_subject');
    await startApp(tester, route: AppRoutes.editDetails);
    await expectGolden(tester, 'own_edit_details');
    await tapText(tester, 'Semester ends');
    await expectGolden(tester, 'own_semester_end');
  });

  testWidgets('classes that are over', (tester) async {
    await startApp(
      tester,
      route: AppRoutes.home,
      withDesignWeek: true,
      clock: () => DateTime(2026, 3, 24, 18),
    );
    await expectGolden(tester, 'own_did_you_go');
    await tapText(tester, 'Went');
    await expectGolden(tester, 'own_went_picked');
    await slide(tester, 'Slide to mark went');
    await expectGolden(tester, 'own_went');
    await tapText(tester, 'Wearable Technology');
    await expectGolden(tester, 'own_not_counted');
  });

  testWidgets('empty states', (tester) async {
    await startApp(tester, route: AppRoutes.home, empty: true);
    await expectGolden(tester, 'own_no_subjects');
    await startApp(tester, route: AppRoutes.home);
    await mark(tester, 'Class cancelled', 'Slide to mark cancelled');
    await expectGolden(tester, 'own_cancelled');
    await mark(tester, 'Holiday today', 'Slide to mark holiday');
    await expectGolden(tester, 'own_holiday');
    await tapText(tester, 'Undo');
    await startApp(tester, route: AppRoutes.home);
    await tapText(tester, 'On duty');
    await expectGolden(tester, 'own_picked');
    await slide(tester, 'Slide to mark on duty');
    await expectGolden(tester, 'own_on_duty');
  });
}
