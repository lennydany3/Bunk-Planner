import 'dart:ui' as ui;

import 'package:bunk_planner/config/app_routes.dart';
import 'package:bunk_planner/config/sample_data.dart';
import 'package:bunk_planner/main.dart';
import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/sync_state.dart';
import 'package:bunk_planner/providers/attendance_provider.dart';
import 'package:bunk_planner/providers/backup_provider.dart';
import 'package:bunk_planner/providers/photo_reader.dart';
import 'package:bunk_planner/providers/reminders.dart';
import 'package:bunk_planner/providers/timetable_sharing.dart';
import 'package:bunk_planner/providers/week_editor.dart';
import 'package:bunk_planner/services/clip_loader.dart';
import 'package:bunk_planner/services/link_service.dart';
import 'package:bunk_planner/utils/dot_scene.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../support/design_week.dart';
import '../support/fake_cloud.dart';
import '../support/fake_links.dart';
import '../support/fake_photos.dart';
import '../support/fakes.dart';
import '../support/fake_share.dart';

/// The Tuesday of the design, before the first class. The semester ends 30 Apr.
final designDay = DateTime(2026, 3, 24, 9);

final _page = GlobalKey();
bool _loaded = false;

/// Starts the real app on [route] with the sample data.
Future<AttendanceProvider> startApp(
  WidgetTester tester, {
  String route = AppRoutes.initial,
  Size size = const Size(390, 844),
  double pixelRatio = 2,
  double textScale = 1,
  EdgeInsets insets = EdgeInsets.zero,
  bool still = true,
  bool signedIn = false,
  bool empty = false,
  bool introDone = false,
  bool withDesignWeek = false,
  bool showSplash = false,
  DateTime Function()? clock,
  FakeNotifications? notifications,
  FakeAccounts? accounts,
  FakeCloud? cloud,
  bool hasBackup = true,
  FakePhotos? photos,
  FakeReader? reader,
  FakeShare? share,
  FakeLinks? links,
}) async {
  tester.view
    ..devicePixelRatio = pixelRatio
    ..physicalSize = size * pixelRatio
    ..padding = FakeViewPadding(
      top: insets.top * pixelRatio,
      bottom: insets.bottom * pixelRatio,
    );
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: still,
    );
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  // Without this, a second app in one test would keep the pages of the first.
  await tester.pumpWidget(const SizedBox.shrink());

  if (!_loaded) {
    _loaded = true;
    await tester.runAsync(() async {
      for (final (family, file) in [
        ('Hanken Grotesk', 'HankenGrotesk'),
        ('DM Mono', 'DMMono-Medium'),
      ]) {
        final font = rootBundle.load('assets/fonts/$file.ttf');
        await (FontLoader(family)..addFont(font)).load();
      }
      await Future.wait(DotClip.values.map(ClipLoader.load));
    });
  }

  final setup = withDesignWeek
      ? designWeek(designDay)
      : sampleTimetable(designDay);
  final attendance = AttendanceProvider(
    database: FakeDatabase(
      empty ? null : setup,
      withDesignWeek ? designPeriods : const [],
    ),
    settingsService: FakeSettings(
      empty
          ? AppSettings(introDone: introDone)
          : AppSettings(
              introDone: introDone,
              askAfterClass: true,
              warnWhenLow: true,
              personName: setup.personName,
              className: setup.className,
              semesterEnds: setup.semesterEnds,
            ),
    ),
    clock: clock ?? () => designDay,
  );
  await attendance.load();
  addTearDown(attendance.dispose);
  final editor = WeekEditor(attendance: attendance, drafts: FakeDrafts());
  await editor.load();
  addTearDown(editor.dispose);
  final reminders = Reminders(
    attendance: attendance,
    service: notifications ?? FakeNotifications(),
  )..start();
  addTearDown(reminders.dispose);
  accounts ??= FakeAccounts(uid: signedIn ? 'ann' : null);
  final photoReader = PhotoReader(
    attendance: attendance,
    editor: editor,
    accounts: accounts,
    photos: photos ?? FakePhotos(),
    reader: reader ?? FakeReader(),
    isAvailable: photos != null || reader != null,
  );
  addTearDown(photoReader.dispose);
  final backup = BackupProvider(
    attendance: attendance,
    accounts: accounts,
    cloud: cloud ?? FakeCloud(),
    store: FakeStore(SyncState(isSignedIn: signedIn)),
    isAvailable: hasBackup,
    onReplaced: editor.discard,
    clock: clock ?? () => designDay,
  );
  addTearDown(backup.dispose);
  await backup.start();
  await backup.done;
  await tester.pumpWidget(
    RepaintBoundary(
      key: _page,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: attendance),
          ChangeNotifierProvider.value(value: editor),
          ChangeNotifierProvider.value(value: reminders),
          ChangeNotifierProvider.value(value: backup),
          ChangeNotifierProvider.value(value: photoReader),
          Provider<LinkService>.value(value: links ?? FakeLinks()),
          Provider.value(
            value: TimetableSharing(
              attendance: attendance,
              service: share ?? FakeShare(),
            ),
          ),
        ],
        child: BunkPlannerApp(initialRoute: route, showSplash: showSplash),
      ),
    ),
  );
  await run(tester, 200);
  return attendance;
}

/// Lets [ms] pass on screen, with real time for decoding images.
Future<void> run(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms; i += 20) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).hitTestable());
  await run(tester, 200);
}

/// Taps a class in the drawing of the day. Touches go to the whole strip.
Future<void> tapBlock(WidgetTester tester, Pattern label) async {
  await tester.tapAt(tester.getCenter(find.bySemanticsLabel(label)));
  await run(tester, 100);
}

Future<void> slide(WidgetTester tester, String label) async {
  await tester.drag(find.bySemanticsLabel(label), const Offset(400, 0));
  await run(tester, 1500);
}

/// Picks a choice on Today and slides to confirm it.
Future<void> mark(WidgetTester tester, String choice, String label) async {
  await tapText(tester, choice);
  await slide(tester, label);
}

/// Compares the page with `goldens/<name>.png`, at 2 pixels per point like
/// the design PNGs.
Future<void> expectGolden(WidgetTester tester, String name) async {
  final box =
      _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ui.Image image;
  await tester.runAsync(() async => image = await box.toImage(pixelRatio: 2));
  await expectLater(image, matchesGoldenFile('goldens/$name.png'));
  image.dispose();
}
