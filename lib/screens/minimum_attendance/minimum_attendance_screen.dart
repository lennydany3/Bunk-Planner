import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../providers/attendance_provider.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';

class MinimumAttendanceScreen extends StatelessWidget {
  const MinimumAttendanceScreen({
    super.key,
    required this.onDone,
    this.pictureKey,
  });

  final VoidCallback onDone;
  final Key? pictureKey;

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    return PageFrame(
      headline: const Headline('Your college wants', 'at least this much.'),
      picture: DotPicture(
        key: pictureKey,
        scene: TextScene('${attendance.minimum}%'),
        tone: DotTone.skip,
        semanticLabel: 'Minimum attendance ${attendance.minimum}%',
      ),
      contentGap: 27,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: AppButton.outlined(
                  '-',
                  semanticLabel: 'Lower the minimum',
                  style: AppTextStyles.stepper,
                  onPressed: attendance.lowerMinimum,
                ),
              ),
              Expanded(
                child: AppButton.outlined(
                  '+',
                  semanticLabel: 'Raise the minimum',
                  style: AppTextStyles.stepper,
                  onPressed: attendance.raiseMinimum,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Every answer uses this number. You can change it later in '
            'Profile.',
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
      bottom: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 34),
        child: AppButton('Continue', onPressed: onDone),
      ),
    );
  }
}
