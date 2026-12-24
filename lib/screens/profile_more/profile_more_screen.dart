import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/backup_provider.dart';
import '../../providers/photo_reader.dart';
import '../../providers/reminders.dart';
import '../../providers/week_editor.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/backup_words.dart';
import '../../utils/dates.dart';
import '../../widgets/app_page.dart';
import '../../widgets/headline.dart';
import '../../widgets/line_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';
import 'widgets/more_actions.dart';

class ProfileMoreScreen extends StatefulWidget {
  const ProfileMoreScreen({super.key});

  @override
  State<ProfileMoreScreen> createState() => _ProfileMoreScreenState();
}

class _ProfileMoreScreenState extends State<ProfileMoreScreen> {
  /// Deleting needs a second tap.
  bool _confirming = false;

  /// Something that takes a moment is going on.
  bool _isBusy = false;
  String? _problem;

  void _open(String route, {Object? arguments}) {
    if (_isBusy) return;
    setState(() => _confirming = false);
    Navigator.of(context).pushNamed(route, arguments: arguments);
  }

  Future<void> _busy(Future<String?> Function() action) async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _problem = null;
    });
    final problem = await action();
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _confirming = false;
      _problem = problem;
    });
  }

  void _logOut() => _busy(() async {
    await context.read<BackupProvider>().signOut();
    return null;
  });

  void _bringBack() => _busy(() async {
    final worked = await context.read<BackupProvider>().bringBack();
    return worked ? null : 'That did not work, so nothing changed.';
  });

  void _deletePhone() => _busy(() async {
    await _emptyPhone();
    return null;
  });

  void _deleteAll() => _busy(() async {
    final result = await context.read<BackupProvider>().deleteAccount();
    switch (result) {
      case DeleteResult.done:
        await _emptyPhone();
        return null;
      case DeleteResult.cancelled:
        return 'Nothing was deleted. Google has to know that it is you.';
      case DeleteResult.noInternet:
        return 'No internet, so nothing was deleted.';
      case DeleteResult.failed:
        return 'That did not work, so nothing was deleted. Try again.';
      case DeleteResult.onlyBackupDeleted:
        return 'The backup is deleted, but not your account. Sign in and try '
            'again.';
    }
  });

  Future<void> _emptyPhone() async {
    final backup = context.read<BackupProvider>();
    final editor = context.read<WeekEditor>();
    final attendance = context.read<AttendanceProvider>();
    final reminders = context.read<Reminders>();
    final navigator = Navigator.of(context);
    // First, so that an empty phone never replaces the backup.
    await backup.forget();
    editor.discard();
    attendance.deleteEverything();
    reminders.cancelAll();
    navigator.pushNamedAndRemoveUntil(AppRoutes.intro, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final backup = context.watch<BackupProvider>();
    final hasPhoto = context.read<PhotoReader>().isAvailable;
    final ends = attendance.semesterEnds;
    void logIn() => _open(AppRoutes.login);
    void openDetails() => _open(AppRoutes.editDetails);

    // Help has no screen yet.
    final count = attendance.classCount;
    final rows = <(String, String, VoidCallback?)>[
      if (count == 0)
        (
          'Timetable',
          'add classes',
          () => hasPhoto
              ? _open(AppRoutes.addTimetable)
              : _open(AppRoutes.classTimes, arguments: true),
        )
      else
        (
          'Timetable',
          count == 1 ? '1 class' : '$count classes',
          () => _open(AppRoutes.week, arguments: 'Profile'),
        ),
      if (count > 0 && hasPhoto)
        ('New timetable', 'from a photo', () => _open(AppRoutes.addTimetable)),
      ('Your details', attendance.personName, openDetails),
      ('Semester ends', ends == null ? '' : dayAndMonth(ends), openDetails),
      (
        'Share timetable',
        'QR code',
        () => _open(AppRoutes.share, arguments: 'Profile'),
      ),
      (
        'Backup',
        backupWords(backup.status, backup.savedAt, attendance.now),
        !backup.isSignedIn
            ? logIn
            : backup.choice != null
            ? () => _open(AppRoutes.keepWhich)
            : backup.check,
      ),
      if (backup.canBringBack) ('Old timetable', 'bring back', _bringBack),
      ('Help', 'v1.0', null),
    ];

    return AppPage(
      child: PageFrame(
        topLeft: TextAction.back(
          'Profile',
          onTap: () => Navigator.of(context).pop(),
        ),
        headline: const Headline('The small stuff,', 'out of your way.'),
        headlineGap: 28,
        content: DecoratedBox(
          decoration: const BoxDecoration(border: Border(top: LineRow.line)),
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Column(
              children: [
                for (final (title, value, onTap) in rows)
                  LineRow(
                    height: 68,
                    title: title,
                    titleStyle: AppTextStyles.bigRow,
                    fitTitle: true,
                    trailing: value,
                    trailingColor: AppColors.greyText,
                    onTap: onTap,
                  ),
              ],
            ),
          ),
        ),
        bottom: MoreActions(
          isSignedIn: backup.isSignedIn,
          isBusy: _isBusy,
          isConfirming: _confirming,
          problem: _problem,
          onLogIn: logIn,
          onLogOut: _logOut,
          onDelete: () => setState(() {
            _confirming = true;
            _problem = null;
          }),
          onKeep: () => setState(() => _confirming = false),
          onDeletePhone: _deletePhone,
          onDeleteAll: _deleteAll,
        ),
      ),
    );
  }
}
