import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../config/app_routes.dart';
import '../../../providers/week_editor.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/tap_target.dart';

/// One button per subject, five in a row, and one to add a subject.
class SubjectButtons extends StatelessWidget {
  const SubjectButtons({super.key});

  static const _perRow = 5;
  static const _gap = 5.0;

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<WeekEditor>();
    final chosen = editor.chosen;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - (_perRow - 1) * _gap) / _perRow - 0.01;
        return Wrap(
          spacing: _gap,
          runSpacing: 8,
          children: [
            for (final subject in editor.subjects)
              _Button(
                subject.code,
                width: width,
                semanticLabel: subject.name,
                isChosen: subject.id == chosen?.id,
                onTap: () => editor.choose(subject),
              ),
            _Button(
              '+ New',
              width: width,
              semanticLabel: 'New subject',
              onTap: () =>
                  Navigator.of(context).pushNamed(AppRoutes.newSubject),
            ),
          ],
        );
      },
    );
  }
}

class _Button extends StatelessWidget {
  const _Button(
    this.text, {
    required this.width,
    required this.semanticLabel,
    this.isChosen,
    required this.onTap,
  });

  final String text;
  final double width;
  final String semanticLabel;
  final bool? isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isWhite = isChosen ?? false;
    return TapTarget(
      semanticLabel: semanticLabel,
      selected: isChosen,
      onActivate: onTap,
      child: Container(
        width: width,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: isWhite ? AppColors.white : AppColors.black,
          border: Border.all(color: AppColors.greyHeadline),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              maxLines: 1,
              style: AppTextStyles.label.copyWith(
                color: isWhite ? AppColors.black : AppColors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
