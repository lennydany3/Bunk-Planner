import 'dart:ui' as ui;

import 'package:bunk_planner/config/app_constants.dart';
import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/screens/shared_timetable/shared_timetable_screen.dart';
import 'package:bunk_planner/theme/app_theme.dart';
import 'package:bunk_planner/utils/timetable_link.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_share.dart';
import 'harness.dart';

void main() {
  testWidgets('send the timetable as an image', (tester) async {
    final share = FakeShare();
    await startApp(
      tester,
      route: AppRoutes.share,
      withDesignWeek: true,
      textScale: 2, // The image does not follow the text size of the phone.
      share: share,
    );
    await tapText(tester, 'Send image');
    await run(tester, 600);
    final png = share.images.single;
    late ui.Image image;
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(png);
      image = (await codec.getNextFrame()).image;
    });
    expect(image.width, 1170);
    await expectLater(image, matchesGoldenFile('goldens/own_share_image.png'));
    image.dispose();
    expect(find.text('Computer Networks'), findsNothing); // Cleaned up.
  });

  testWidgets('send a link without attendance', (tester) async {
    final share = FakeShare();
    final attendance = await startApp(
      tester,
      route: AppRoutes.share,
      withDesignWeek: true,
      share: share,
    );
    await tapText(tester, 'Send link');
    final before = share.texts.single;
    expect(before, contains('timetable\n${AppConstants.siteUrl}/#'));
    final sent = decodeTimetable(Uri.parse(before.split('\n').last).fragment)!;
    expect(sent.classes, attendance.sharedTimetable!.classes);
    expect(sent.classes, hasLength(28));

    attendance.addClass(attendance.subjects.first, attended: false);
    await tapText(tester, 'Send link');
    expect(share.texts.last, before);
  });

  testWidgets('says when it did not work', (tester) async {
    final share = FakeShare()..fails = true;
    await startApp(tester, route: AppRoutes.share, share: share);
    await tapText(tester, 'Send link');
    await tapText(tester, 'Send image');
    await run(tester, 600);
    share.fails = false;
    await tapText(tester, 'Try link again');
    await tapText(tester, 'Try image again');
    await run(tester, 600);
    expect(share.texts, hasLength(1));
    expect(share.images, hasLength(1));
    expect(find.text('Send link'), findsOneWidget);
    expect(find.text('Send image'), findsOneWidget);
  });

  testWidgets('nothing to share without classes', (tester) async {
    await startApp(tester, route: AppRoutes.share, empty: true);
    await run(tester, 900);
    expect(find.text('Add classes first'), findsOneWidget);
    expect(find.text('Send link'), findsNothing);
  });

  testWidgets('the website', (tester) async {
    final attendance = await startApp(tester, withDesignWeek: true);
    final page = GlobalKey();
    Future<void> open(String? data) => tester.pumpWidget(
      RepaintBoundary(
        key: page,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.data,
          builder: (_, _) => SharedTimetableScreen(
            timetable: data == null ? null : decodeTimetable(data),
            today: DateTime.wednesday,
          ),
        ),
      ),
    );
    await open(encodeTimetable(attendance.sharedTimetable!));
    expect(find.text('Monday to Friday.'), findsOneWidget);
    expect(find.text('Break'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Thursday, 1:15 to 2:45, Machine Learning'),
      findsOneWidget,
    );
    final box =
        page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late ui.Image image;
    await tester.runAsync(() async => image = await box.toImage(pixelRatio: 2));
    await expectLater(image, matchesGoldenFile('goldens/own_website.png'));
    image.dispose();

    await open('AAAA');
    expect(find.text('This link is broken,'), findsOneWidget);
  });
}
