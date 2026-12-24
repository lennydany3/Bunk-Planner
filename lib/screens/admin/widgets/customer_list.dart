import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../providers/admin_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/backup_words.dart';
import '../../../utils/customer_facts.dart';
import '../../../widgets/headline.dart';
import '../../../widgets/line_row.dart';
import '../../../widgets/page_frame.dart';
import '../../../widgets/text_action.dart';
import '../../../widgets/text_row.dart';

/// Everyone with a backup, the last one saved first.
class CustomerList extends StatefulWidget {
  const CustomerList({super.key});

  @override
  State<CustomerList> createState() => _CustomerListState();
}

class _CustomerListState extends State<CustomerList> {
  final _words = TextEditingController();

  @override
  void initState() {
    super.initState();
    _words.addListener(_search);
  }

  void _search() => context.read<AdminProvider>().search(_words.text);

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final found = admin.found;
    final note =
        admin.problem ??
        (admin.count == 0
            ? 'Nobody has backed up yet. Guests never show up here.'
            : found.isEmpty
            ? 'Nobody matches that.'
            : null);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PageFrame.sideMargin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextAction(
                'Refresh',
                underlined: true,
                alignment: Alignment.centerLeft,
                onTap: admin.refresh,
              ),
              TextAction('Log out', underlined: true, onTap: admin.signOut),
            ],
          ),
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.centerLeft,
            child: Headline(
              '${admin.count} ${admin.count == 1 ? 'customer' : 'customers'},',
              '${admin.lowCount} below minimum.',
            ),
          ),
          const SizedBox(height: 16),
          TextRow(
            title: 'Search',
            controller: _words,
            longest: 40,
            isLast: true,
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                note,
                style: AppTextStyles.note.copyWith(color: AppColors.greySoft),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 34),
              itemCount: found.length,
              itemBuilder: (context, i) {
                final customer = found[i];
                final isChosen = customer.uid == admin.chosen?.uid;
                return LineRow(
                  height: 56,
                  title: [
                    customer.name,
                    if (customer.className.isNotEmpty) customer.className,
                  ].join(', '),
                  leading: switch (customer.savedAt) {
                    final at? => dayWords(at, admin.now),
                    null => '-',
                  },
                  leadingWidth: 100,
                  trailing: customerStatus(customer),
                  color: isChosen || admin.chosen == null
                      ? AppColors.white
                      : AppColors.greyHeadline,
                  selected: isChosen,
                  onTap: () => admin.choose(customer.uid),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
