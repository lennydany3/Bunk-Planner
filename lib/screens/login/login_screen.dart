import 'package:flutter/widgets.dart';

import '../../config/feature_flags.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onDone, this.pictureKey});

  /// Runs after choosing to continue without an account.
  final VoidCallback onDone;
  final Key? pictureKey;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _askedForGoogle = false;

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      headline: const Headline('Save your skips,', 'on any phone.'),
      picture: DotPicture(
        key: widget.pictureKey,
        scene: const ClipScene(DotClip.door),
        tone: DotTone.skip,
        semanticLabel: DotClip.door.description,
      ),
      smallestPicture: 0, // The text matters more on a small phone.
      contentGap: 27,
      content: Semantics(
        liveRegion: true,
        child: Text(
          _askedForGoogle && !FeatureFlags.googleBackup
              ? 'Backup is coming later. Continue without an account for now. '
                    'Everything works on this phone.'
              : 'Sign in to back up your timetable and attendance. No account? '
                    'Everything still works on this phone.',
          style: AppTextStyles.bodySmall,
        ),
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          AppButton(
            'Continue with Google',
            onPressed: () => setState(() => _askedForGoogle = true),
          ),
          const SizedBox(height: 12),
          AppButton.outlined(
            'Continue without account',
            onPressed: widget.onDone,
          ),
          const SizedBox(height: 22),
          const _Terms(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// The links open nothing until the pages exist.
class _Terms extends StatelessWidget {
  const _Terms();

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(
      color: AppColors.white,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.white,
    );
    return Text.rich(
      const TextSpan(
        text: 'By continuing you agree to the ',
        children: [
          TextSpan(text: 'Terms', style: link),
          TextSpan(text: ' and '),
          TextSpan(text: 'Privacy Policy', style: link),
          TextSpan(text: '. We never ask for your college portal password.'),
        ],
      ),
      style: AppTextStyles.terms.copyWith(color: AppColors.greyText),
    );
  }
}
