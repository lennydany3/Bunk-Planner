import 'package:flutter/widgets.dart';

import '../../config/feature_flags.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';

class AddTimetableScreen extends StatelessWidget {
  const AddTimetableScreen({
    super.key,
    required this.onTypeIn,
    this.pictureKey,
  });

  final VoidCallback onTypeIn;
  final Key? pictureKey;

  @override
  Widget build(BuildContext context) {
    const hasPhoto = FeatureFlags.timetablePhoto;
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
        hasPhoto
            ? 'Pick a photo or screenshot of your timetable. Your classes get '
                  'filled in for you.'
            : 'Add your subjects and weekly classes. It takes a few minutes.',
        style: AppTextStyles.body,
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          if (hasPhoto) ...[
            // Reading a photo is not built yet.
            AppButton('Upload timetable photo', height: 48, onPressed: () {}),
            const SizedBox(height: 12),
            AppButton.outlined(
              'Type it in myself',
              height: 48,
              onPressed: onTypeIn,
            ),
            const SizedBox(height: 38),
          ] else ...[
            AppButton('Type it in myself', onPressed: onTypeIn),
            const SizedBox(height: 34),
          ],
        ],
      ),
    );
  }
}
