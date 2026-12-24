import 'package:flutter/widgets.dart';

import 'app_page.dart';
import 'headline.dart';
import 'line_row.dart';
import 'page_frame.dart';
import 'text_action.dart';

/// The layout of the pages where the timetable is entered: a headline, a list
/// and one or two buttons.
class EditPage extends StatelessWidget {
  const EditPage({
    super.key,
    required this.line1,
    required this.line2,
    required this.rows,
    this.note,
    this.ask,
    required this.buttons,
  });

  final String line1;
  final String line2;
  final List<Widget> rows;

  /// Below the rows.
  final Widget? note;

  /// Takes the place of [buttons] while something has to be decided.
  final Widget? ask;

  /// Side by side. They make room for the keyboard while typing.
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    final isTyping = MediaQuery.viewInsetsOf(context).bottom > 0;
    return AppPage(
      child: PageFrame(
        topLeft: TextAction(
          '< Back',
          semanticLabel: 'Back',
          alignment: Alignment.centerLeft,
          onTap: () => Navigator.of(context).pop(),
        ),
        headline: Headline(line1, line2),
        headlineGap: 28,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rows.isNotEmpty)
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: const BoxDecoration(
                  border: Border(top: LineRow.line),
                ),
                child: Column(children: rows),
              ),
            if (note case final note?)
              Padding(padding: const EdgeInsets.only(top: 16), child: note),
          ],
        ),
        bottom: isTyping
            ? const SizedBox(height: 8)
            : Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 34),
                child:
                    ask ??
                    Row(
                      spacing: 8,
                      children: [
                        for (final button in buttons) Expanded(child: button),
                      ],
                    ),
              ),
      ),
    );
  }
}
