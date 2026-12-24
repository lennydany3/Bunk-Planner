import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../config/app_routes.dart';
import '../providers/photo_reader.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/dot_tone.dart';
import '../utils/dot_scene.dart';
import 'app_button.dart';
import 'dot_picture.dart';
import 'headline.dart';
import 'page_frame.dart';

/// A tab with nothing to show yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.topLeft = '',
    this.topRight,
    required this.line1,
    required this.line2,
    required this.clip,
    required this.tone,
    this.isOpen = true,
    this.pictureKey,
    this.button,
  });

  /// Before the first subject.
  EmptyState.noSubjects(
    BuildContext context, {
    super.key,
    this.isOpen = true,
    this.pictureKey,
  }) : topLeft = '',
       topRight = null,
       line1 = 'Nothing here yet,',
       line2 = 'add your classes.',
       clip = DotClip.classroom,
       tone = DotTone.go,
       button = AppButton(
         'Add classes',
         onPressed: () => context.read<PhotoReader>().isAvailable
             ? Navigator.of(context).pushNamed(AppRoutes.addTimetable)
             : Navigator.of(context)
                   .pushNamed(AppRoutes.classTimes, arguments: true),
       );

  final String topLeft;
  final Widget? topRight;
  final String line1;
  final String line2;
  final DotClip clip;
  final DotTone tone;

  /// Whether this tab is showing and may use the shared picture.
  final bool isOpen;
  final Key? pictureKey;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      topLeft: Text(
        topLeft,
        style: AppTextStyles.label.copyWith(color: AppColors.greyText),
      ),
      topRight: topRight,
      headline: Headline(line1, line2),
      picture: isOpen
          ? DotPicture(
              key: pictureKey,
              scene: ClipScene(clip),
              tone: tone,
              semanticLabel: clip.description,
            )
          : const SizedBox.shrink(),
      content: const SizedBox.shrink(),
      bottom: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: button == null
            ? const SizedBox.shrink()
            : SizedBox(width: double.infinity, child: button),
      ),
    );
  }
}
