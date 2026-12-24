import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/attendance_provider.dart';
import '../providers/backup_provider.dart';

/// Refreshes the attendance when a class ends and at midnight, and reads it
/// again when the app comes back to the screen. Also tells the backup when the
/// app comes and goes.
class KeepCurrent extends StatefulWidget {
  const KeepCurrent({super.key, required this.child});

  final Widget child;

  @override
  State<KeepCurrent> createState() => _KeepCurrentState();
}

class _KeepCurrentState extends State<KeepCurrent> {
  /// Looks again at least this often, in case the phone's clock was changed.
  static const _longestWait = Duration(minutes: 15);

  late final AttendanceProvider _attendance = context.read();
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final backup = context.read<BackupProvider>();
    _lifecycle = AppLifecycleListener(
      onResume: _attendance.reload,
      onShow: backup.appShown,
      onHide: backup.appHidden,
    );
    _attendance.addListener(_schedule);
    _schedule();
  }

  void _refresh() => _attendance.refresh();

  void _schedule() {
    final wait = _attendance.nextChange.difference(_attendance.now);
    _timer?.cancel();
    _timer = Timer(
      Duration(
        milliseconds:
            math.min(wait.inMilliseconds, _longestWait.inMilliseconds) + 1,
      ),
      _refresh,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _attendance.removeListener(_schedule);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
