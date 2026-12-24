import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import 'app_button.dart';

/// An outlined button that needs a second tap.
class ConfirmButton extends StatefulWidget {
  const ConfirmButton(this.label, {super.key, required this.onConfirmed});

  final String label;
  final VoidCallback onConfirmed;

  @override
  State<ConfirmButton> createState() => _ConfirmButtonState();
}

class _ConfirmButtonState extends State<ConfirmButton> {
  bool _confirming = false;

  @override
  Widget build(BuildContext context) {
    return AppButton.outlined(
      _confirming ? 'Tap to confirm' : widget.label,
      fill: _confirming ? AppColors.blue : AppColors.black,
      onPressed: _confirming
          ? widget.onConfirmed
          : () => setState(() => _confirming = true),
    );
  }
}
