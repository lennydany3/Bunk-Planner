import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import 'widgets/admin_door.dart';
import 'widgets/customer_details.dart';
import 'widgets/customer_list.dart';

/// Everyone with a backup, for the admin only. Wide windows show the list and
/// one customer side by side.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  static const _wide = 900.0;
  static const _column = 440.0;
  static const _widest = 620.0;

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    if (admin.stage != AdminStage.ready) return const AdminDoor();
    final chosen = admin.chosen;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= _wide;
            final details = chosen == null
                ? null
                : CustomerDetails(
                    key: ValueKey(chosen.uid),
                    customer: chosen,
                    now: admin.now,
                    onBack: isWide ? null : () => admin.choose(null),
                  );
            return Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isWide || details == null)
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _column),
                        child: const CustomerList(),
                      ),
                    ),
                  if (isWide || details != null)
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _widest),
                        child: details ?? const SizedBox.expand(),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
