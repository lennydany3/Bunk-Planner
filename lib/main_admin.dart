import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/app_constants.dart';
import 'providers/admin_provider.dart';
import 'screens/admin/admin_screen.dart';
import 'services/admin_service.dart';
import 'theme/app_theme.dart';

/// The website for the admin: everyone with a backup. It is not part of the
/// app: `flutter build web -t lib/main_admin.dart`.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AdminProvider(service: AdminService())..start(),
      child: MaterialApp(
        title: '${AppConstants.appName} admin',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.data,
        home: const AdminScreen(),
      ),
    ),
  );
}
