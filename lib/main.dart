import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/app_constants.dart';
import 'config/app_routes.dart';
import 'config/feature_flags.dart';
import 'config/sample_data.dart';
import 'providers/attendance_provider.dart';
import 'providers/backup_provider.dart';
import 'providers/photo_reader.dart';
import 'providers/reminders.dart';
import 'providers/timetable_sharing.dart';
import 'providers/week_editor.dart';
import 'screens/splash/splash_screen.dart';
import 'services/account_service.dart';
import 'services/attendance_database.dart';
import 'services/clip_loader.dart';
import 'services/cloud_service.dart';
import 'services/draft_service.dart';
import 'services/link_service.dart';
import 'services/notification_service.dart';
import 'services/photo_service.dart';
import 'services/reader_service.dart';
import 'services/settings_service.dart';
import 'services/share_service.dart';
import 'services/sync_store.dart';
import 'theme/app_theme.dart';
import 'utils/dot_scene.dart';
import 'widgets/keep_current.dart';
import 'widgets/notification_link.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final attendance = AttendanceProvider(
    database: AttendanceDatabase(),
    settingsService: SettingsService(),
    // Only with `flutter run --dart-define=SAMPLE=true`, for an empty app.
    sample: kDebugMode && const bool.fromEnvironment('SAMPLE')
        ? sampleTimetable
        : null,
  );
  final editor = WeekEditor(attendance: attendance, drafts: DraftService());
  await Future.wait([attendance.load(), editor.load()]);
  final reminders = Reminders(
    attendance: attendance,
    service: NotificationService(),
  )..start();
  final accounts = AccountService();
  final photos = PhotoReader(
    attendance: attendance,
    editor: editor,
    accounts: accounts,
    photos: PhotoService(),
    reader: ReaderService(AppConstants.readerUrl),
    isAvailable:
        FeatureFlags.googleBackup &&
        FeatureFlags.timetablePhoto &&
        AppConstants.readerUrl != '',
  );
  final backup = BackupProvider(
    attendance: attendance,
    accounts: accounts,
    cloud: CloudService(),
    store: SyncStore(),
    isAvailable: FeatureFlags.googleBackup,
    onReplaced: editor.discard,
  );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: attendance),
        ChangeNotifierProvider.value(value: editor),
        ChangeNotifierProvider.value(value: reminders),
        ChangeNotifierProvider.value(value: backup),
        ChangeNotifierProvider.value(value: photos),
        Provider(create: (_) => LinkService()),
        Provider(
          create: (_) =>
              TimetableSharing(attendance: attendance, service: ShareService()),
        ),
      ],
      child: BunkPlannerApp(
        initialRoute: attendance.introDone ? AppRoutes.home : AppRoutes.intro,
        showSplash: true,
      ),
    ),
  );
  unawaited(backup.start());
  // Ready before a page needs them, so pictures change without waiting.
  for (final clip in DotClip.values) {
    await ClipLoader.load(clip);
  }
}

class BunkPlannerApp extends StatefulWidget {
  const BunkPlannerApp({
    super.key,
    this.initialRoute = AppRoutes.initial,
    this.showSplash = false,
  });

  final String initialRoute;

  /// Whether the logo plays first.
  final bool showSplash;

  @override
  State<BunkPlannerApp> createState() => _BunkPlannerAppState();
}

class _BunkPlannerAppState extends State<BunkPlannerApp> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars,
      child: KeepCurrent(
        child: NotificationLink(
          navigator: _navigator,
          child: MaterialApp(
            navigatorKey: _navigator,
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.data,
            builder: widget.showSplash
                ? (_, child) => SplashScreen(child: child!)
                : null,
            initialRoute: widget.initialRoute,
            onGenerateRoute: AppRoutes.onGenerateRoute,
            onGenerateInitialRoutes: AppRoutes.onGenerateInitialRoutes,
          ),
        ),
      ),
    );
  }
}
