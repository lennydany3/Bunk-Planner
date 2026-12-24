import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/backup_provider.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/backup_words.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';
import 'widgets/copy_choice.dart';

/// The phone and the backup differ. Nothing is replaced before someone says
/// which one to keep.
class KeepWhichScreen extends StatefulWidget {
  const KeepWhichScreen({super.key});

  @override
  State<KeepWhichScreen> createState() => _KeepWhichScreenState();
}

class _KeepWhichScreenState extends State<KeepWhichScreen> {
  /// Null until one is picked.
  bool? _keepPhone;
  bool _isSaving = false;
  String? _problem;

  Future<void> _keep({required bool phone}) async {
    if (_isSaving) return;
    final backup = context.read<BackupProvider>();
    final attendance = context.read<AttendanceProvider>();
    setState(() {
      _isSaving = true;
      _problem = null;
    });
    final worked = await backup.choose(keepPhone: phone);
    if (!mounted) return;
    if (!worked) {
      setState(() {
        _isSaving = false;
        _problem =
            'That did not work, so nothing changed. Try again with '
            'internet.';
      });
      return;
    }
    if (!attendance.introDone) attendance.finishIntro();
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }

  Future<void> _logOut() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    await context.read<BackupProvider>().signOut();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final backup = context.watch<BackupProvider>();
    final attendance = context.watch<AttendanceProvider>();
    final choice = backup.choice;
    final cloud = choice?.cloud;
    final now = attendance.now;
    final keepPhone = _keepPhone;
    final savedAt = choice?.source?.savedAt;
    final changedAt = attendance.changedAt;
    final isOtherAccount = choice != null && cloud == null;

    return AppPage(
      child: PageFrame(
        topLeft: TextAction(
          'Later',
          alignment: Alignment.centerLeft,
          onTap: () => Navigator.of(context).pop(),
        ),
        headline: isOtherAccount
            ? const Headline('Another account,', 'same timetable?')
            : const Headline('Two timetables,', 'keep which one?'),
        headlineGap: 28,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CopyChoice(
              title: 'This phone',
              facts: copyFacts(backup.onPhone),
              changed: changedAt == null
                  ? 'last change not known'
                  : 'changed ${momentWords(changedAt, now)}',
              isPicked: keepPhone ?? false,
              onTap: isOtherAccount
                  ? null
                  : () => setState(() => _keepPhone = true),
            ),
            if (cloud != null) ...[
              const SizedBox(height: 8),
              CopyChoice(
                title: 'Google backup',
                facts: copyFacts(cloud),
                changed: savedAt == null
                    ? 'last change not known'
                    : 'changed ${momentWords(savedAt, now)}',
                isPicked: keepPhone == false,
                onTap: () => setState(() => _keepPhone = false),
              ),
            ],
            const SizedBox(height: 20),
            Semantics(
              liveRegion: true,
              child: Text(
                _problem ??
                    (isOtherAccount
                        ? 'It was backed up to another Google account. Nothing '
                              'is uploaded unless you say so.'
                        : switch (keepPhone) {
                            null => 'Pick one. The other one gets replaced.',
                            true => 'The backup gets replaced for good.',
                            false =>
                              'You can bring the one on this phone back in '
                                  'Profile, More.',
                          }),
                style: AppTextStyles.note,
              ),
            ),
          ],
        ),
        bottom: Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 34),
          child: isOtherAccount
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    AppButton(
                      _isSaving ? 'One moment' : 'Put it in this account',
                      onPressed: () => _keep(phone: true),
                    ),
                    AppButton.outlined('Log out', onPressed: _logOut),
                  ],
                )
              : keepPhone == null
              ? const SizedBox(height: 56)
              : AppButton(
                  _isSaving
                      ? 'One moment'
                      : keepPhone
                      ? 'Keep this phone'
                      : 'Keep the backup',
                  onPressed: () => _keep(phone: keepPhone),
                ),
        ),
      ),
    );
  }
}
