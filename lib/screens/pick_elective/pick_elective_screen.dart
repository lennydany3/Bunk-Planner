import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/photo_reader.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/choice_row.dart';
import '../../widgets/headline.dart';
import '../../widgets/line_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';

/// One question for every code that stands for several subjects.
class PickElectiveScreen extends StatefulWidget {
  const PickElectiveScreen({super.key});

  @override
  State<PickElectiveScreen> createState() => _PickElectiveScreenState();
}

class _PickElectiveScreenState extends State<PickElectiveScreen> {
  int _index = 0;

  void _back() {
    if (_index > 0) {
      setState(() => _index--);
    } else {
      context.read<PhotoReader>().cancel();
      Navigator.of(context).pop();
    }
  }

  void _next() {
    final reader = context.read<PhotoReader>();
    if (_index + 1 < reader.choices.length) {
      setState(() => _index++);
    } else {
      reader.finish();
      Navigator.of(context).pushReplacementNamed(AppRoutes.checkTimetable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reader = context.watch<PhotoReader>();
    final choices = reader.choices;
    if (_index >= choices.length) return const AppPage(child: SizedBox());
    final choice = choices[_index];
    final isPicked = reader.hasPicked(choice);
    final pick = reader.pickFor(choice);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AppPage(
        child: PageFrame(
          topLeft: TextAction(
            '< Back',
            semanticLabel: 'Back',
            alignment: Alignment.centerLeft,
            onTap: _back,
          ),
          topRight: Text(
            '${_index + 1} of ${choices.length}',
            style: AppTextStyles.label.copyWith(color: AppColors.greyText),
          ),
          headline: Headline(
            '${choice.code} has ${choice.options.length} options,',
            'which is yours?',
          ),
          headlineGap: 28,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: const BoxDecoration(
                  border: Border(top: LineRow.line),
                ),
                child: Column(
                  children: [
                    for (final option in [...choice.options, null])
                      ChoiceRow(
                        option ?? 'None of these',
                        isPicked: isPicked && pick == option,
                        onTap: () => reader.choose(choice, option),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Your timetable lists more than one subject under '
                '${choice.code}. Pick the one you take.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.greySoft,
                ),
              ),
            ],
          ),
          bottom: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 34),
            child: SizedBox(
              width: double.infinity,
              child: isPicked
                  ? AppButton('Continue', onPressed: _next)
                  : const AppButton.waiting('Pick one'),
            ),
          ),
        ),
      ),
    );
  }
}
