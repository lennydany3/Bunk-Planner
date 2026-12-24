import 'package:flutter/widgets.dart';

import '../../../theme/app_text_styles.dart';
import '../../../theme/dot_tone.dart';
import '../../../utils/dot_scene.dart';
import '../../../widgets/dot_picture.dart';

/// All five clips in both colours. Pictures out of view stand still.
class AllClips extends StatelessWidget {
  const AllClips({super.key});

  @override
  Widget build(BuildContext context) {
    final tones = DotTone.values;
    return ListView.builder(
      itemCount: DotClip.values.length * tones.length,
      itemBuilder: (context, i) {
        final clip = DotClip.values[i ~/ tones.length];
        final tone = tones[i % tones.length];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Text(
                '${clip.name}, ${tone.name}',
                style: AppTextStyles.label,
              ),
            ),
            AspectRatio(
              aspectRatio: 390 / 321,
              child: DotPicture(
                scene: ClipScene(clip),
                tone: tone,
                semanticLabel: clip.description,
              ),
            ),
          ],
        );
      },
    );
  }
}
