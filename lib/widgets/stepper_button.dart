import 'dart:async';

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'tap_target.dart';

/// The small "-" or "+". Keeps going while held down.
class StepperButton extends StatefulWidget {
  const StepperButton(
    this.text, {
    super.key,
    required this.semanticLabel,
    required this.onTap,
    this.boxed = false,
  });

  final String text;
  final String semanticLabel;
  final VoidCallback onTap;

  /// With a border around it.
  final bool boxed;

  @override
  State<StepperButton> createState() => _StepperButtonState();
}

class _StepperButtonState extends State<StepperButton> {
  Timer? _repeat;

  void _start() => _repeat ??= Timer.periodic(
    const Duration(milliseconds: 90),
    (_) => widget.onTap(),
  );

  void _stop() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      excludeFromSemantics: true,
      onLongPressStart: (_) => _start(),
      onLongPressEnd: (_) => _stop(),
      onLongPressCancel: _stop,
      child: TapTarget(
        semanticLabel: widget.semanticLabel,
        onActivate: widget.onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: widget.boxed
              ? BoxDecoration(border: Border.all(color: AppColors.greyHeadline))
              : null,
          child: Center(
            child: Text(
              widget.text,
              style:
                  (widget.boxed
                          ? AppTextStyles.boxedStepper
                          : AppTextStyles.stepper)
                      .copyWith(color: AppColors.white),
            ),
          ),
        ),
      ),
    );
  }
}
