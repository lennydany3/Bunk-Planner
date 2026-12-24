import 'dart:ui' as ui;

import 'package:bunk_planner/providers/admin_provider.dart';
import 'package:bunk_planner/screens/admin/admin_screen.dart';
import 'package:bunk_planner/services/admin_service.dart';
import 'package:bunk_planner/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../support/fake_admin.dart';
import 'harness.dart';

final _page = GlobalKey();

Future<AdminProvider> open(
  WidgetTester tester,
  FakeAdmin service, {
  Size size = const Size(1200, 900),
}) async {
  await startApp(tester, size: size); // Loads the fonts and clips.
  final admin = AdminProvider(service: service, clock: () => designDay);
  addTearDown(admin.dispose);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _page,
      child: ChangeNotifierProvider.value(
        value: admin,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.data,
          home: const AdminScreen(),
        ),
      ),
    ),
  );
  await admin.start();
  await run(tester, 200);
  return admin;
}

Future<void> picture(WidgetTester tester, String name) async {
  final box =
      _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ui.Image image;
  await tester.runAsync(() async => image = await box.toImage());
  await expectLater(image, matchesGoldenFile('goldens/$name.png'));
  image.dispose();
}

void main() {
  FakeAdmin full() => FakeAdmin(people: [damaged(), arun(designDay)]);

  testWidgets('the admin sees everyone and one customer', (tester) async {
    await open(tester, full(), size: const Size(1200, 1900));
    expect(find.text('Arun K, CSE-A'), findsNothing);

    await tapText(tester, 'Continue with Google');
    expect(find.text('2 customers,'), findsOneWidget);
    expect(find.text('20 Mar'), findsOneWidget);
    await tapText(tester, 'Arun K, CSE-A');
    expect(find.text('uid-arun'), findsOneWidget);
    await picture(tester, 'own_admin');
    await tapText(tester, 'No name');
    expect(find.text('backup is damaged.'), findsOneWidget);
  });

  testWidgets('anyone else is sent away and signed out', (tester) async {
    final service = full()..isAdmin = false;
    final admin = await open(tester, service);
    await tapText(tester, 'Continue with Google');
    expect(find.text("You're not admin,"), findsOneWidget);
    expect(find.textContaining('someone@example.com'), findsOneWidget);
    expect(service.isSignedIn, isFalse);
    expect(admin.found, isEmpty);
    await picture(tester, 'own_admin_refused');

    service.isAdmin = true;
    await tapText(tester, 'Use another account');
    expect(find.text('2 customers,'), findsOneWidget);
  });

  testWidgets('on a phone a customer opens over the list', (tester) async {
    await open(tester, full(), size: const Size(360, 640));
    await tapText(tester, 'Continue with Google');
    await tapText(tester, 'Arun K, CSE-A');
    expect(find.text('2 customers,'), findsNothing);
    await tapText(tester, '< Customers');
    expect(find.text('2 customers,'), findsOneWidget);
  });

  testWidgets('search, and logging out leaves nothing behind', (tester) async {
    final admin = await open(tester, full());
    await tapText(tester, 'Continue with Google');
    await tester.enterText(find.byType(TextField), 'machine');
    await run(tester, 100);
    expect(find.text('No name'), findsNothing);
    await tapText(tester, 'Log out');
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(admin.count, 0);
    expect(admin.found, isEmpty);
  });

  testWidgets('problems are said in words', (tester) async {
    final service = full()..closesWindow = true;
    final admin = await open(tester, service);
    await tapText(tester, 'Continue with Google');
    expect(admin.stage, AdminStage.signedOut);
    expect(admin.problem, isNull); // Closing the window is not an error.

    service
      ..closesWindow = false
      ..problem = const PopupBlocked();
    await tapText(tester, 'Continue with Google');
    expect(find.textContaining('Allow popups'), findsOneWidget);

    service.problem = null;
    await tapText(tester, 'Continue with Google');
    service.problem = Exception('offline');
    await tapText(tester, 'Refresh');
    expect(find.textContaining('did not work'), findsOneWidget);
    expect(find.text('Arun K, CSE-A'), findsOneWidget); // Still there.
  });
}
