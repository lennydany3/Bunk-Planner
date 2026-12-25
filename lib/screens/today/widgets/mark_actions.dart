import 'package:flutter/widgets.dart';

import '../../../widgets/text_action.dart';

/// What sliding does once it is picked.
enum MarkChoice {
  went('Went', 'Slide to mark went'),
  skipped('Skipped', 'Slide to skip'),
  cancelled('Class cancelled', 'Slide to mark cancelled'),
  onDuty('On duty', 'Slide to mark on duty'),
  holiday('Holiday today', 'Slide to mark holiday');

  const MarkChoice(this.label, this.slideLabel);

  final String label;
  final String slideLabel;

  /// Answers "Did you go?" for a class that is over.
  bool get isAnswer => this == went || this == skipped;
}

/// Picks what the slide bar does. Tapping the picked one again lets go of it.
class MarkActions extends StatelessWidget {
  const MarkActions({
    super.key,
    required this.choices,
    required this.picked,
    required this.onPicked,
  });

  final List<MarkChoice> choices;
  final MarkChoice? picked;
  final ValueChanged<MarkChoice?> onPicked;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      // Large text needs a second line.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          for (final choice in choices)
            TextAction(
              choice.label,
              underlined: true,
              selected: choice == picked,
              alignment: choice == choices.first
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              onTap: () => onPicked(choice == picked ? null : choice),
            ),
        ],
      ),
    );
  }
}
