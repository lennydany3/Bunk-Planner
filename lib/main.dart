import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/app_constants.dart';
import 'config/app_routes.dart';
import 'config/sample_data.dart';
import 'models/timetable_data.dart';
import 'providers/attendance_provider.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(
    ChangeNotifierProvider(
      // Sample data is for debug builds only.
      create: (_) =>
          AttendanceProvider(kDebugMode ? sampleData : TimetableData.empty),
      child: const BunkPlannerApp(),
    ),
  );
}

class BunkPlannerApp extends StatelessWidget {
  const BunkPlannerApp({super.key, this.initialRoute = AppRoutes.initial});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars,
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.data,
        initialRoute: initialRoute,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        onGenerateInitialRoutes: AppRoutes.onGenerateInitialRoutes,
      ),
    );
  }
}
