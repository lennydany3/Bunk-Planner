import 'package:material_ui/material_ui.dart';

/// The black page every screen sits on. Very wide screens keep a phone width.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.child});

  static const _widest = 480.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
