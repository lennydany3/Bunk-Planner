import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Temporary page to check fonts, colours and assets on a real phone.
class FoundationCheckScreen extends StatelessWidget {
  const FoundationCheckScreen({super.key});

  static const _swatches = [
    AppColors.white,
    AppColors.yellow,
    AppColors.blue,
    AppColors.greySoft,
    AppColors.greyText,
    AppColors.greyHeadline,
    AppColors.tileBorder,
    AppColors.line,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Foundation check', style: AppTextStyles.label),
            const SizedBox(height: 14),
            Text('Skip DBMS today,', style: AppTextStyles.headline),
            Text(
              '3 skips left.',
              style: AppTextStyles.headline.copyWith(
                color: AppColors.greyHeadline,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                for (final color in _swatches)
                  Expanded(
                    child: ColoredBox(color: color, child: _swatchBox),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('75%', style: AppTextStyles.bigValue),
            Text('Your details', style: AppTextStyles.bigRow),
            Text('Networks', style: AppTextStyles.row),
            Text('Yellow means you can skip.', style: AppTextStyles.body),
            Text('Every answer uses this.', style: AppTextStyles.bodySmall),
            Text('39 of 49 attended', style: AppTextStyles.detail),
            Text('Uses 1 Maths, 1 DBMS', style: AppTextStyles.note),
            Text('Continue with Google', style: AppTextStyles.button),
            Text('10:00 last one', style: AppTextStyles.label),
            Text('Days off', style: AppTextStyles.tabLabel),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: Image.asset(
                'assets/images/logo.png',
                width: 96,
                semanticLabel: 'Bunk Planner logo',
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _swatchBox = SizedBox(height: 32);
}
