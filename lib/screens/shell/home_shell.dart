import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/backup_provider.dart';
import '../../providers/reminders.dart';
import '../../theme/dot_tone.dart';
import '../../widgets/app_page.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/page_glitch.dart';
import '../../widgets/pixel_tab_bar.dart';
import '../days_off/days_off_screen.dart';
import '../profile/profile_screen.dart';
import '../subjects/subjects_screen.dart';
import '../today/today_screen.dart';

/// The four tabs. The tab bar stays in place and every tab keeps its state.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.startTab = AppRoutes.todayTab});

  final int startTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Today and Days off share one picture, so one breaks up into the other.
  final _picture = GlobalKey();
  late int _index = widget.startTab;

  bool _hasAsked = false;

  /// Another phone saved a different timetable. Asks once, and only if no
  /// other page is open. Profile, More has it as well.
  void _askWhichToKeep() {
    if (_hasAsked || !mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    _hasAsked = true;
    Navigator.of(context).pushNamed(AppRoutes.keepWhich);
  }

  void _open(int index) {
    setState(() => _index = index);
    if (index == AppRoutes.profileTab) {
      context.read<Reminders>().profileOpened();
    }
  }

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    if (!_hasAsked &&
        context.select((BackupProvider backup) => backup.choice != null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _askWhichToKeep());
    }
    final tone = switch (_index) {
      0 => TodayScreen.toneOf(attendance),
      1 => DaysOffScreen.toneOf(attendance),
      2 when attendance.subjects.isEmpty => DotTone.go,
      _ => DotTone.skip,
    };
    final tabs = [
      TodayScreen(isOpen: _index == 0, pictureKey: _picture),
      DaysOffScreen(isOpen: _index == 1, pictureKey: _picture),
      const SubjectsScreen(),
      ProfileScreen(isOpen: _index == 3),
    ];
    return AppPage(
      child: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _index,
              sizing: StackFit.expand,
              children: [
                for (final (i, tab) in tabs.indexed)
                  TickerMode(enabled: i == _index, child: tab),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PageFrame.sideMargin,
              0,
              PageFrame.sideMargin,
              8,
            ),
            child: GlitchLayer(
              tone: tone,
              isPinnedToBottom: true,
              child: PixelTabBar(index: _index, tone: tone, onChanged: _open),
            ),
          ),
        ],
      ),
    );
  }
}
