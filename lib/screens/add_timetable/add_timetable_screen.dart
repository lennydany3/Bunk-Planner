import 'package:flutter/widgets.dart';

import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';

class AddTimetableScreen extends StatelessWidget {
  const AddTimetableScreen({super.key, required this.onDone, this.pictureKey});

  /// Both buttons end here until Phase 5 adds what they open.
  final VoidCallback onDone;
  final Key? pictureKey;

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      headline: const Headline('Add your classes,', 'only once.'),
      picture: DotPicture(
        key: pictureKey,
        scene: const ClipScene(DotClip.classroom),
        tone: DotTone.go,
        semanticLabel: DotClip.classroom.description,
      ),
      contentGap: 27,
      content: Text(
        'Pick a photo or screenshot of your timetable. Your classes get '
        'filled in for you.',
        style: AppTextStyles.body,
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          AppButton('Upload timetable photo', height: 48, onPressed: onDone),
          const SizedBox(height: 12),
          AppButton.outlined(
            'Type it in myself',
            height: 48,
            onPressed: onDone,
          ),
          const SizedBox(height: 38),
        ],
      ),
    );
  }
}
