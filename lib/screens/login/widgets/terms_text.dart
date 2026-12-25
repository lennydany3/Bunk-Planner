import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../config/app_constants.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// The line about the terms, with two links in it.
class TermsText extends StatefulWidget {
  const TermsText({super.key, required this.onOpen});

  /// The text is 20 high. This much around a link counts too, which makes 44.
  static const reach = 12.0;

  final ValueChanged<String> onOpen;

  @override
  State<TermsText> createState() => _TermsTextState();
}

class _TermsTextState extends State<TermsText> {
  static const _before = 'By continuing you agree to the ';
  static const _terms = 'Terms';
  static const _between = ' and ';
  static const _privacy = 'Privacy Policy';
  static const _after = '. We never ask for your college portal password.';

  final _text = GlobalKey();

  // For screen readers and touches right on the words.
  late final _onTerms = TapGestureRecognizer()
    ..onTap = () => widget.onOpen(AppConstants.termsUrl);
  late final _onPrivacy = TapGestureRecognizer()
    ..onTap = () => widget.onOpen(AppConstants.privacyUrl);

  @override
  void dispose() {
    _onTerms.dispose();
    _onPrivacy.dispose();
    super.dispose();
  }

  /// A touch next to the words opens the closest link within reach.
  void _onTapUp(TapUpDetails details) {
    final paragraph = _text.currentContext!.findRenderObject()!;
    if (paragraph is! RenderParagraph) return;
    final at = paragraph.globalToLocal(details.globalPosition);
    double distanceTo(int start, int length) {
      var closest = double.infinity;
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + length),
      );
      for (final box in boxes) {
        final rect = box.toRect();
        if (!rect.inflate(TermsText.reach + 2).contains(at)) continue;
        final nearest = Offset(
          at.dx.clamp(rect.left, rect.right),
          at.dy.clamp(rect.top, rect.bottom),
        );
        final distance = (at - nearest).distance;
        if (distance < closest) closest = distance;
      }
      return closest;
    }

    final terms = distanceTo(_before.length, _terms.length);
    final privacy = distanceTo(
      _before.length + _terms.length + _between.length,
      _privacy.length,
    );
    if (terms.isInfinite && privacy.isInfinite) return;
    widget.onOpen(
      terms <= privacy ? AppConstants.termsUrl : AppConstants.privacyUrl,
    );
  }

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(
      color: AppColors.white,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.white,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: _onTapUp,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TermsText.reach),
        child: Text.rich(
          key: _text,
          TextSpan(
            text: _before,
            children: [
              TextSpan(text: _terms, style: link, recognizer: _onTerms),
              const TextSpan(text: _between),
              TextSpan(text: _privacy, style: link, recognizer: _onPrivacy),
              const TextSpan(text: _after),
            ],
          ),
          style: AppTextStyles.terms.copyWith(color: AppColors.greyText),
        ),
      ),
    );
  }
}
