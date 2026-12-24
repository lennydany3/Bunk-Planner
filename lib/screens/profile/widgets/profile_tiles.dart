import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../config/app_routes.dart';
import '../../../providers/attendance_provider.dart';
import '../../../widgets/stepper_button.dart';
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
                    StepperButton(
                      '-',
                      semanticLabel: 'Lower the minimum',
                      onTap: attendance.lowerMinimum,
                    ),
                    StepperButton(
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
                    Navigator.of(context).pushNamed(AppRoutes.editSubjects),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
