import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'page_glitch.dart';

/// The black page every screen sits on. Very wide screens keep a phone width.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.child});

  static const _widest = 480.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final glitch = PageGlitch.of(context);
    // The page below shows through until its squares are gone.
    final isOpening =
        glitch != null &&
        glitch.betweenRoutes &&
        glitch.changing &&
        !glitch.leaving;
    return Scaffold(
      backgroundColor: isOpening ? AppColors.black.withAlpha(0) : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _widest),
            child: child,
          ),
        ),
      ),
    );
  }
}
