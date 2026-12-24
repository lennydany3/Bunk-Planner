import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../config/app_routes.dart';
import '../../../providers/attendance_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/tap_target.dart';
import 'profile_tile.dart';

/// The four tiles under the semester grid.
class ProfileTiles extends StatelessWidget {
  const ProfileTiles({super.key});

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    return Column(
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: ProfileTile(
                value: '${attendance.minimum}%',
                label: 'Minimum',
                trailing: Row(
                  children: [
                    _Stepper(
                      '-',
                      semanticLabel: 'Lower the minimum',
                      onTap: attendance.lowerMinimum,
                    ),
                    _Stepper(
                      '+',
                      semanticLabel: 'Raise the minimum',
                      onTap: attendance.raiseMinimum,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ProfileTile.toggle(
                label: 'Ask after class',
                on: attendance.askAfterClass,
                onTap: attendance.toggleAskAfterClass,
              ),
            ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: ProfileTile.toggle(
                label: 'Warn when low',
                on: attendance.warnWhenLow,
                onTap: attendance.toggleWarnWhenLow,
              ),
            ),
            Expanded(
              child: ProfileTile(
                value: '${attendance.subjects.length}',
                label: 'Edit subjects',
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.addTimetable),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper(this.text, {required this.semanticLabel, required this.onTap});

  final String text;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapTarget(
      semanticLabel: semanticLabel,
      onActivate: onTap,
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Text(
            text,
            style: AppTextStyles.stepper.copyWith(color: AppColors.white),
          ),
        ),
      ),
    );
  }
}
