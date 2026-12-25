import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/backup_provider.dart';
import '../../services/link_service.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import 'widgets/terms_text.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onDone, this.pictureKey})
    : line1 = 'Save your skips,',
      line2 = 'on any phone.',
      text =
          'Sign in to back up your timetable and attendance. No account? '
          'Everything still works on this phone.',
      without = 'Continue without account',
      onWithout = onDone;

  /// Before reading a photo, which needs an account.
  const LoginScreen.forPhoto({
    super.key,
    required this.onDone,
    required this.onWithout,
  }) : line1 = 'Sign in to use this,',
       line2 = "it's free.",
       text =
           'Everyone shares a small number of photos a day, so this part needs '
           'an account.',
       without = 'Type it in instead',
       pictureKey = null;

  final String line1;
  final String line2;
  final String text;

  /// The button for people who do not want an account.
  final String without;
  final VoidCallback onWithout;

  /// Runs after signing in, if nothing else has to be asked.
  final VoidCallback onDone;
  final Key? pictureKey;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String get _usual => widget.text;

  late String _text = _usual;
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

  Future<void> _open(String url) async {
    final worked = await context.read<LinkService>().open(url);
    if (worked || !mounted) return;
    setState(() => _text = 'That page did not open. It is at $url');
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      headline: Headline(widget.line1, widget.line2),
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
            widget.without,
            onPressed: () {
              if (!_isSigningIn) widget.onWithout();
            },
          ),
          const SizedBox(height: 22 - TermsText.reach),
          TermsText(onOpen: _open),
          const SizedBox(height: 32 - TermsText.reach),
        ],
      ),
    );
  }
}
