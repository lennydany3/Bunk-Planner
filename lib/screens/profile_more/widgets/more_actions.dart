import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/ask_bar.dart';
import '../../../widgets/text_action.dart';

/// Signing in or out, and deleting. Nothing is deleted with the first tap.
class MoreActions extends StatelessWidget {
  const MoreActions({
    super.key,
    required this.isSignedIn,
    required this.isBusy,
    required this.isConfirming,
    required this.problem,
    required this.onLogIn,
    required this.onLogOut,
    required this.onDelete,
    required this.onKeep,
    required this.onDeletePhone,
    required this.onDeleteAll,
  });

  final bool isSignedIn;
  final bool isBusy;
  final bool isConfirming;

  /// What went wrong the last time, or null.
  final String? problem;
  final VoidCallback onLogIn;
  final VoidCallback onLogOut;

  /// The first tap.
  final VoidCallback onDelete;

  /// Changed their mind.
  final VoidCallback onKeep;
  final VoidCallback onDeletePhone;
  final VoidCallback onDeleteAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (problem case final problem?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  problem,
                  style: AppTextStyles.note.copyWith(color: AppColors.white),
                ),
              ),
            ),
          if (isBusy)
            AppButton.outlined('One moment', onPressed: () {})
          else if (isSignedIn && isConfirming) ...[
            AskBar(
              question:
                  'Delete everything on this phone only, or your '
                  'account and backup too?',
              yes: 'Phone and account',
              onYes: onDeleteAll,
              no: 'This phone',
              onNo: onDeletePhone,
            ),
            TextAction(
              'Delete nothing',
              underlined: true,
              alignment: Alignment.centerLeft,
              onTap: onKeep,
            ),
          ] else
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: AppButton(
                    isSignedIn ? 'Log out' : 'Sign in',
                    onPressed: isSignedIn ? onLogOut : onLogIn,
                  ),
                ),
                Expanded(
                  child: AppButton.outlined(
                    isConfirming ? 'Tap to confirm' : 'Delete data',
                    fill: isConfirming ? AppColors.blue : AppColors.black,
                    onPressed: isConfirming ? onDeletePhone : onDelete,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
