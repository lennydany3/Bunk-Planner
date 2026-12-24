import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/backup_provider.dart';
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
  static const _usual =
      'Sign in to back up your timetable and attendance. No account? '
      'Everything still works on this phone.';

  String _text = _usual;
  bool _isSigningIn = false;

  Future<void> _signIn() async {
    final backup = context.read<BackupProvider>();
    if (_isSigningIn) return;
    if (!backup.isAvailable) {
      setState(
        () => _text =
            'Backup is coming later. Continue without an account for now. '
            'Everything works on this phone.',
      );
      return;
    }
    setState(() {
      _isSigningIn = true;
      _text = _usual;
    });
    final result = await backup.signIn();
    if (!mounted) return;
    setState(() {
      _isSigningIn = false;
      _text = switch (result) {
        SignInResult.noInternet =>
          'No internet. Continue without an account and sign in later.',
        SignInResult.failed =>
          'Google did not let you in. Try again, or continue without an '
              'account.',
        _ => _usual,
      };
    });
    final navigator = Navigator.of(context);
    switch (result) {
      case SignInResult.done:
        widget.onDone();
      case SignInResult.restored:
        navigator.pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
      case SignInResult.choosing:
        navigator.pushNamed(AppRoutes.keepWhich);
      case SignInResult.cancelled ||
          SignInResult.noInternet ||
          SignInResult.failed:
    }
  }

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
        child: Text(_text, style: AppTextStyles.bodySmall),
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          AppButton(
            _isSigningIn ? 'Signing in' : 'Continue with Google',
            onPressed: _signIn,
          ),
          const SizedBox(height: 12),
          AppButton.outlined(
            'Continue without account',
            onPressed: () {
              if (!_isSigningIn) widget.onDone();
            },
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
