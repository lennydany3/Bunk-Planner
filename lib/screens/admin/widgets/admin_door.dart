import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../providers/admin_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/dot_tone.dart';
import '../../../utils/dot_scene.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_page.dart';
import '../../../widgets/dot_picture.dart';
import '../../../widgets/headline.dart';
import '../../../widgets/page_frame.dart';

/// Before the list: signing in, waiting, or not being the admin.
class AdminDoor extends StatelessWidget {
  const AdminDoor({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final isRefused = admin.stage == AdminStage.notAdmin;
    final (line1, line2) = switch (admin.stage) {
      AdminStage.notAdmin => ("You're not admin,", 'nothing to see here.'),
      AdminStage.loading => ('Getting everyone,', 'hold on.'),
      _ => ('Bunk admin,', 'staff only.'),
    };
    final waiting = switch (admin.stage) {
      AdminStage.starting || AdminStage.loading => 'One moment',
      AdminStage.signingIn => 'Signing in',
      _ => null,
    };
    final note =
        admin.problem ??
        switch (admin.refused) {
          final email? when isRefused => '$email has no access to this page.',
          _ => 'Sign in with the admin Google account.',
        };
    final clip = isRefused ? DotClip.gate : DotClip.door;
    const side = EdgeInsets.symmetric(horizontal: PageFrame.sideMargin);
    return AppPage(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 60),
            Padding(
              padding: side,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Headline(line1, line2),
              ),
            ),
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 390 / 321,
              child: DotPicture(
                scene: ClipScene(clip),
                tone: isRefused ? DotTone.go : DotTone.skip,
                semanticLabel: clip.description,
              ),
            ),
            const SizedBox(height: 27),
            Padding(
              padding: side,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  note,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: side,
              child: waiting == null
                  ? AppButton(
                      isRefused
                          ? 'Use another account'
                          : 'Continue with Google',
                      onPressed: admin.signIn,
                    )
                  : AppButton.waiting(waiting),
            ),
            const SizedBox(height: 34),
          ],
        ),
      ),
    );
  }
}
