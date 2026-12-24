import 'package:flutter/widgets.dart';

import '../../../models/reader_problem.dart';
import '../../../widgets/app_button.dart';

/// What makes sense after a problem. Typing it in always does.
class ProblemActions extends StatelessWidget {
  const ProblemActions({
    super.key,
    required this.problem,
    required this.secondsLeft,
    required this.onAgain,
    required this.onNewPhoto,
    required this.onSignIn,
    required this.onTypeIn,
  });

  final ReaderProblem problem;
  final int secondsLeft;
  final VoidCallback onAgain;
  final VoidCallback onNewPhoto;
  final VoidCallback onSignIn;
  final VoidCallback onTypeIn;

  @override
  Widget build(BuildContext context) {
    final (String, VoidCallback)? first = switch (problem) {
      ReaderProblem.noInternet || ReaderProblem.down => ('Try again', onAgain),
      ReaderProblem.busy when secondsLeft > 0 => ('$secondsLeft', () {}),
      ReaderProblem.busy => ('Try again', onAgain),
      ReaderProblem.unreadable ||
      ReaderProblem.notATimetable => ('New photo', onNewPhoto),
      ReaderProblem.signIn => ('Sign in', onSignIn),
      ReaderProblem.dailyLimit => null,
    };
    final isWaiting = problem == ReaderProblem.busy && secondsLeft > 0;
    return Row(
      spacing: 8,
      children: [
        if (first case (final label, final onPressed))
          Expanded(
            child: isWaiting
                ? AppButton.outlined(
                    label,
                    semanticLabel: 'Wait $label seconds',
                    onPressed: onPressed,
                  )
                : AppButton(label, onPressed: onPressed),
          ),
        Expanded(
          child: first == null
              ? AppButton('Type it in', onPressed: onTypeIn)
              : AppButton.outlined('Type it in', onPressed: onTypeIn),
        ),
      ],
    );
  }
}
