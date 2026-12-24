import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../config/app_routes.dart';
import '../providers/attendance_provider.dart';
import '../providers/reminders.dart';

/// Opens the right page when a notification is tapped, and lets the background
/// code know whether the app is on screen.
class NotificationLink extends StatefulWidget {
  const NotificationLink({
    super.key,
    required this.navigator,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigator;
  final Widget child;

  @override
  State<NotificationLink> createState() => _NotificationLinkState();
}

class _NotificationLinkState extends State<NotificationLink> {
  late final Reminders _reminders = context.read();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _reminders
      ..isOnScreen = true
      ..addListener(_open);
    _lifecycle = AppLifecycleListener(
      onShow: () => _reminders.isOnScreen = true,
      onHide: () => _reminders.isOnScreen = false,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  /// Today for a class of today, otherwise Subjects.
  void _open() {
    final navigator = widget.navigator.currentState;
    if (!mounted || navigator == null) return;
    final recordId = _reminders.takeOpened();
    final attendance = context.read<AttendanceProvider>();
    if (recordId == null || !attendance.introDone) return;
    final isToday = attendance.focusOnRecord(recordId);
    navigator.pushNamedAndRemoveUntil(
      AppRoutes.home,
      (_) => false,
      arguments: isToday ? AppRoutes.todayTab : AppRoutes.subjectsTab,
    );
  }

  @override
  void dispose() {
    _reminders
      ..removeListener(_open)
      ..isOnScreen = false;
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
