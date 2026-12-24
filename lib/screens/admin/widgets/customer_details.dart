import 'package:flutter/widgets.dart';

import '../../../models/class_record.dart';
import '../../../models/customer.dart';
import '../../../models/timetable_copy.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/answers.dart';
import '../../../utils/backup_format.dart';
import '../../../utils/backup_words.dart';
import '../../../utils/customer_facts.dart';
import '../../../utils/dates.dart';
import '../../../utils/timetable_of.dart';
import '../../../widgets/headline.dart';
import '../../../widgets/line_row.dart';
import '../../../widgets/page_frame.dart';
import '../../../widgets/text_action.dart';
import '../../../widgets/timetable_picture.dart';
import '../../../widgets/week_grid.dart';

/// Everything in the backup of one customer. Only for looking.
class CustomerDetails extends StatelessWidget {
  const CustomerDetails({
    super.key,
    required this.customer,
    required this.now,
    this.onBack,
  });

  final Customer customer;
  final DateTime now;

  /// Null while the list is next to it.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final copy = customer.copy;
    final savedAt = switch (customer.savedAt) {
      final at? => momentWords(at, now),
      null => 'not known',
    };
    final history = copy == null ? const <ClassRecord>[] : historyOf(copy);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: PageFrame.sideMargin),
          sliver: SliverList.list(
            children: [
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: onBack == null
                    ? null
                    : TextAction.back('Customers', onTap: onBack!),
              ),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerLeft,
                child: Headline('${customer.name},', switch (copy) {
                  final copy? => '${overallOf(copy).percentLabel} attended.',
                  null when customer.fault == BackupFault.newer =>
                    'uses a newer app.',
                  null => 'backup is damaged.',
                }),
              ),
              if (copy != null) ...[
                _Title('Subjects'),
                for (final (:subject, :result) in answersOf(copy))
                  LineRow(
                    height: 48,
                    title: subject.name,
                    titleStyle: AppTextStyles.step,
                    trailing:
                        '${result.attended}/${result.held}  '
                        '${result.percentLabel}  ${subjectStatus(result)}',
                    trailingColor: result.skipsLeft > 0
                        ? AppColors.yellow
                        : AppColors.blue,
                  ),
                if (timetableOf(copy.book) case final timetable?) ...[
                  _Title('Timetable'),
                  WeekGridDays(
                    dayCount: timetable.dayCount,
                    today: now.weekday,
                  ),
                  TimetableClasses(timetable),
                ],
              ],
              _Title('Details'),
              if (copy != null) ..._details(copy),
              _Fact('Last backup', savedAt),
              _Fact('User ID', customer.uid),
              if (copy != null) ...[
                _Title('Class history'),
                if (history.isEmpty)
                  Text(
                    'No classes recorded yet.',
                    style: AppTextStyles.note.copyWith(
                      color: AppColors.greySoft,
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (copy != null)
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: PageFrame.sideMargin,
            ),
            sliver: SliverList.builder(
              itemCount: history.length,
              itemBuilder: (_, i) => LineRow(
                height: 44,
                leading: dayAndMonth(history[i].date),
                leadingWidth: 84,
                title: copy.book.subject(history[i].subjectId).name,
                titleStyle: AppTextStyles.step,
                trailing: _wordFor(history[i].status),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 34)),
      ],
    );
  }

  static String _wordFor(ClassStatus status) => switch (status) {
    ClassStatus.attended => 'went',
    ClassStatus.skipped => 'skipped',
    ClassStatus.cancelled => 'cancelled',
    ClassStatus.onDuty => 'on duty',
  };

  static List<Widget> _details(TimetableCopy copy) {
    final settings = copy.settings;
    final counts = statusCounts(copy);
    final overall = overallOf(copy);
    return [
      _Fact('Class', settings.className.isEmpty ? '-' : settings.className),
      _Fact('Hours', '${overall.attended} of ${overall.held} attended'),
      _Fact('Minimum', '${settings.minimum}%'),
      _Fact('Semester ends', switch (settings.semesterEnds) {
        final day? => '${dayAndMonth(day)} ${day.year}',
        null => 'not set',
      }),
      _Fact('Classes a week', '${copy.book.slots.length}'),
      for (final MapEntry(key: status, value: count) in counts.entries)
        _Fact('Recorded as ${_wordFor(status)}', '$count'),
      _Fact('Ask after class', settings.askAfterClass ? 'on' : 'off'),
      _Fact('Warn when low', settings.warnWhenLow ? 'on' : 'off'),
    ];
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(top: 32, bottom: 10),
    margin: const EdgeInsets.only(bottom: 8),
    decoration: const BoxDecoration(border: Border(bottom: LineRow.line)),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: AppTextStyles.label.copyWith(color: AppColors.greyText),
      ),
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.name, this.value);

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => LineRow(
    height: 44,
    title: name,
    titleStyle: AppTextStyles.step.copyWith(color: AppColors.greySoft),
    trailing: value,
  );
}
