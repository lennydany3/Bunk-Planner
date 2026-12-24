import 'dart:async';

import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/services/account_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_cloud.dart';
import 'harness.dart';

/// Signing in, choosing and deleting the way someone does it.
void main() {
  Finder text(String part) => find.textContaining(part).hitTestable();

  testWidgets('signing in on a new phone brings everything back', (
    tester,
  ) async {
    final window = Completer<void>();
    final accounts = FakeAccounts()..window = window.future;
    final attendance = await startApp(
      tester,
      route: AppRoutes.login,
      empty: true,
      accounts: accounts,
      cloud: otherBackup(),
    );
    await tapText(tester, 'Continue with Google');
    expect(text('Signing in'), findsOneWidget);
    window.complete();
    await run(tester, 800);
    expect(attendance.subjects.map((s) => s.name), ['Physics', 'Law']);
    expect(attendance.introDone, true);
    expect(text('Subjects'), findsOneWidget); // The tabs of Today.
  });

  testWidgets('closing the window is fine, no internet is said', (
    tester,
  ) async {
    final accounts = FakeAccounts()..next = null;
    await startApp(tester, route: AppRoutes.login, accounts: accounts);
    await tapText(tester, 'Continue with Google');
    expect(text('Sign in to back up'), findsOneWidget);
    expect(text('Continue with Google'), findsOneWidget);
    accounts.problem = const AccountOffline();
    await tapText(tester, 'Continue with Google');
    expect(
      text('No internet. Continue without an account and sign in later.'),
      findsOneWidget,
    );
  });

  testWidgets('choosing the backup, and bringing the old one back', (
    tester,
  ) async {
    final attendance = await startApp(
      tester,
      route: AppRoutes.login,
      cloud: otherBackup(),
    );
    final before = attendance.subjects.length;
    await tapText(tester, 'Continue with Google');
    await run(tester, 600);
    expect(text('2 subjects, 60 hours'), findsOneWidget);
    expect(text('changed yesterday 9:12'), findsOneWidget);
    expect(text('Keep the backup'), findsNothing); // Nothing is picked yet.
    await tapText(tester, 'Google backup');
    await tapText(tester, 'Keep the backup');
    await run(tester, 800);
    expect(attendance.subjects, hasLength(2));
    await tapText(tester, 'Profile');
    await tapText(tester, 'More');
    await run(tester, 600);
    await tester.ensureVisible(find.text('Old timetable'));
    await tapText(tester, 'Old timetable');
    await run(tester, 400);
    expect(attendance.subjects, hasLength(before));
  });

  testWidgets('deciding later changes nothing, Backup asks again', (
    tester,
  ) async {
    final cloud = otherBackup();
    final attendance = await startApp(
      tester,
      route: AppRoutes.home,
      introDone: true,
      signedIn: true,
      cloud: cloud,
    );
    await run(tester, 800);
    expect(text('Pick one.'), findsOneWidget); // Asked when opening.
    await tapText(tester, 'Later');
    await run(tester, 600);
    await tapText(tester, 'Profile');
    await tapText(tester, 'More');
    await run(tester, 600);
    expect(attendance.subjects.length, greaterThan(2));
    expect(cloud.writes, 0);
    await tapText(tester, 'pick one');
    await run(tester, 600);
    expect(text('Pick one.'), findsOneWidget);
  });

  testWidgets('logging out keeps the phone', (tester) async {
    final attendance = await startApp(
      tester,
      route: AppRoutes.profileMore,
      signedIn: true,
    );
    await tapText(tester, 'Log out');
    await run(tester, 200);
    expect(text('off, sign in'), findsOneWidget);
    expect(text('Sign in'), findsOneWidget);
    expect(attendance.subjects, isNotEmpty);
  });

  testWidgets('deleting while signed in', (tester) async {
    final cloud = FakeCloud();
    final attendance = await startApp(
      tester,
      route: AppRoutes.profileMore,
      signedIn: true,
      cloud: cloud,
    );
    await tapText(tester, 'Delete data');
    await tapText(tester, 'Delete nothing');
    expect(attendance.subjects, isNotEmpty);
    await tapText(tester, 'Delete data');
    cloud.isOffline = true;
    await tapText(tester, 'Phone and account');
    expect(text('No internet, so nothing was deleted.'), findsOneWidget);
    expect(attendance.subjects, isNotEmpty);
    cloud.isOffline = false;
    await tapText(tester, 'Delete data');
    await tapText(tester, 'Phone and account');
    await run(tester, 800);
    expect(attendance.subjects, isEmpty);
    expect(cloud.documents, isEmpty);
    expect(attendance.introDone, false);
  });

  testWidgets('deleting only this phone keeps the backup', (tester) async {
    final cloud = FakeCloud();
    final attendance = await startApp(
      tester,
      route: AppRoutes.profileMore,
      signedIn: true,
      cloud: cloud,
    );
    await tapText(tester, 'Delete data');
    await tapText(tester, 'This phone');
    await run(tester, 800);
    expect(attendance.subjects, isEmpty);
    expect(cloud.copyOf('ann')!.book.subjects, isNotEmpty);
  });
}
