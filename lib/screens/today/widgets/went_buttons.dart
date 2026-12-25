import 'package:flutter/widgets.dart';

import '../../../widgets/app_button.dart';
import 'mark_actions.dart';

/// Picks the answer to "Did you go?" for a class that is over. Sliding then
/// saves it.
class WentButtons extends StatelessWidget {
  const WentButtons({super.key, required this.onPicked});

  final ValueChanged<MarkChoice> onPicked;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        for (final choice in [MarkChoice.went, MarkChoice.skipped])
          Expanded(
            child: AppButton.outlined(
              choice.label,
              onPressed: () => onPicked(choice),
            ),
          ),
      ],
    );
  }
}
