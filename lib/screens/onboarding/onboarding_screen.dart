import 'package:flutter/widgets.dart';

import '../../config/app_constants.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/slide_bar.dart';
import '../../widgets/text_action.dart';
import 'widgets/step_bars.dart';

typedef _Step = ({
  String line1,
  String line2,
  String body,
  DotClip clip,
  DotTone tone,
  String slide,
});

/// The three intro pages.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({
    super.key,
    required this.step,
    required this.onNext,
    required this.onSkipIntro,
    this.pictureKey,
  });

  static const steps = 3;

  static const List<_Step> _steps = [
    (
      line1: 'Can you skip it?',
      line2: 'Know in a second.',
      body:
          'Yellow means you can skip. You also see how many skips you have '
          'left in each subject.',
      clip: DotClip.road,
      tone: DotTone.skip,
      slide: 'Slide to continue',
    ),
    (
      line1: 'Skipped too much?',
      line2: 'It warns you.',
      body:
          'Blue means go to class. You also see how many classes bring you '
          'back to safe.',
      clip: DotClip.gate,
      tone: DotTone.go,
      slide: 'Slide to continue',
    ),
    (
      line1: 'Going home?',
      line2: 'Check first.',
      body: 'Pick the days you want off and see what happens to every subject.',
      clip: DotClip.train,
      tone: DotTone.skip,
      slide: 'Slide to start',
    ),
  ];

  /// From 0 to 2.
  final int step;
  final VoidCallback onNext;
  final VoidCallback onSkipIntro;
  final Key? pictureKey;

  @override
  Widget build(BuildContext context) {
    final page = _steps[step];
    return PageFrame(
      topLeft: Text(AppConstants.appName, style: AppTextStyles.label),
      topRight: TextAction(
        'Skip intro',
        color: AppColors.greyNote,
        onTap: onSkipIntro,
      ),
      headline: Headline(page.line1, page.line2),
      picture: DotPicture(
        key: pictureKey,
        scene: ClipScene(page.clip),
        tone: page.tone,
        semanticLabel: page.clip.description,
      ),
      contentGap: 27,
      content: Text(page.body, style: AppTextStyles.body),
      bottom: Column(
        children: [
          const SizedBox(height: 12),
          StepBars(step: step, count: steps),
          const SizedBox(height: 20),
          SlideBar(label: page.slide, tone: page.tone, onSlid: onNext),
          const SizedBox(height: 34),
        ],
      ),
    );
  }
}
