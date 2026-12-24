import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/backup_provider.dart';
import '../../providers/photo_reader.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';

/// From a photo, or by hand.
class AddTimetableScreen extends StatefulWidget {
  const AddTimetableScreen({
    super.key,
    required this.onTypeIn,
    this.pictureKey,
    this.topLeft,
  });

  final VoidCallback onTypeIn;
  final Key? pictureKey;
  final Widget? topLeft;

  @override
  State<AddTimetableScreen> createState() => _AddTimetableScreenState();
}

class _AddTimetableScreenState extends State<AddTimetableScreen> {
  /// Camera or gallery comes next.
  bool _isPicking = false;
  bool _isOpen = false;
  String? _problem;

  Future<void> _upload() async {
    final backup = context.read<BackupProvider>();
    if (!backup.isSignedIn) {
      await Navigator.of(context).pushNamed(AppRoutes.photoSignIn);
      if (!mounted || !backup.isSignedIn) return;
    }
    setState(() => _isPicking = true);
  }

  Future<void> _pick({required bool withCamera}) async {
    if (_isOpen) return; // Android opens only one at a time.
    _isOpen = true;
    final navigator = Navigator.of(context);
    try {
      final isPicked = await context.read<PhotoReader>().pick(
        withCamera: withCamera,
      );
      if (!mounted) return;
      setState(() => _problem = null);
      if (isPicked) await navigator.pushNamed(AppRoutes.readingPhoto);
    } on Exception {
      if (!mounted) return;
      setState(
        () => _problem = withCamera
            ? 'The camera did not open. Pick a photo instead.'
            : 'The gallery did not open. Try the camera.',
      );
    } finally {
      _isOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = context.read<PhotoReader>().isAvailable;
    return PageFrame(
      topLeft: widget.topLeft,
      headline: const Headline('Add your classes,', 'only once.'),
      picture: DotPicture(
        key: widget.pictureKey,
        scene: const ClipScene(DotClip.classroom),
        tone: DotTone.go,
        semanticLabel: DotClip.classroom.description,
      ),
      contentGap: 27,
      content: Semantics(
        liveRegion: _problem != null,
        child: Text(
          _problem ??
              (hasPhoto
                  ? 'Pick a photo or screenshot of your timetable. Your '
                        'classes get filled in for you.'
                  : 'Add your subjects and weekly classes. It takes a few '
                        'minutes.'),
          style: AppTextStyles.body,
        ),
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          if (hasPhoto) ...[
            if (_isPicking)
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: AppButton(
                      'Camera',
                      height: 48,
                      onPressed: () => _pick(withCamera: true),
                    ),
                  ),
                  Expanded(
                    child: AppButton(
                      'Gallery',
                      height: 48,
                      onPressed: () => _pick(withCamera: false),
                    ),
                  ),
                ],
              )
            else
              AppButton(
                'Upload timetable photo',
                height: 48,
                onPressed: _upload,
              ),
            const SizedBox(height: 8),
            Text(
              'Get the whole table in, with the days on the left.',
              style: AppTextStyles.terms.copyWith(color: AppColors.greyText),
            ),
            const SizedBox(height: 12),
            AppButton.outlined(
              'Type it in myself',
              height: 48,
              onPressed: widget.onTypeIn,
            ),
            const SizedBox(height: 38),
          ] else ...[
            AppButton('Type it in myself', onPressed: widget.onTypeIn),
            const SizedBox(height: 34),
          ],
        ],
      ),
    );
  }
}
