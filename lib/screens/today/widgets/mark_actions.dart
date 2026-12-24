import 'package:flutter/widgets.dart';

import '../../../widgets/text_action.dart';

/// Links for a class that does not take place, or a day without any.
class MarkActions extends StatelessWidget {
  const MarkActions({
    super.key,
    required this.onCancelled,
    required this.onHoliday,
  });

  /// Null when the class in focus is already cancelled.
  final VoidCallback? onCancelled;
  final VoidCallback onHoliday;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (onCancelled case final onCancelled?)
          TextAction(
            'Class cancelled',
            underlined: true,
            alignment: Alignment.centerLeft,
            onTap: onCancelled,
          )
        else
          const SizedBox(height: 44),
        TextAction('Holiday today', underlined: true, onTap: onHoliday),
      ],
    );
  }
}
