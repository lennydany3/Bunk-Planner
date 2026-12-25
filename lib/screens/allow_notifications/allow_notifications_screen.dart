import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../providers/reminders.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';

/// Says what notifications are for before Android asks. Setup goes on with any
/// answer.
class AllowNotificationsScreen extends StatefulWidget {
  const AllowNotificationsScreen({
    super.key,
    required this.onDone,
    this.pictureKey,
  });

  final VoidCallback onDone;
  final Key? pictureKey;

  @override
  State<AllowNotificationsScreen> createState() =>
      _AllowNotificationsScreenState();
}

class _AllowNotificationsScreenState extends State<AllowNotificationsScreen> {
  bool _isAsking = false;

  Future<void> _allow() async {
    if (_isAsking) return; // A second tap must not skip the next page.
    _isAsking = true;
    await context.read<Reminders>().turnOnBoth();
    _isAsking = false;
    if (mounted) widget.onDone();
  }

  void _notNow() {
    if (!_isAsking) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      headline: const Headline('Want a nudge?', 'Only when it matters.'),
      picture: DotPicture(
        key: widget.pictureKey,
        scene: const ClipScene(DotClip.classroom),
        tone: DotTone.go,
        semanticLabel: DotClip.classroom.description,
      ),
      contentGap: 27,
      content: Text(
        'Bunk asks if you went after each class, and warns you when your '
        'skips run low. You can change this later in Profile.',
        style: AppTextStyles.body,
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          AppButton('Allow notifications', onPressed: _allow),
          const SizedBox(height: 12),
          AppButton.outlined('Not now', onPressed: _notNow),
          const SizedBox(height: 34),
        ],
      ),
    );
  }
}
