import 'package:flutter/widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/tap_target.dart';

/// A square tile with a big value above a small label.
class ProfileTile extends StatelessWidget {
  const ProfileTile({
    super.key,
    required this.value,
    required this.label,
    this.trailing,
    this.onTap,
  }) : on = null;

  /// A switch. Yellow while [on].
  const ProfileTile.toggle({
    super.key,
    required this.label,
    required bool this.on,
    required this.onTap,
  }) : value = on ? 'On' : 'Off',
       trailing = null;

  final String value;
  final String label;

  /// Next to the value.
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool? on;

  @override
  Widget build(BuildContext context) {
    final lit = on ?? false;
    final ink = lit ? AppColors.black : AppColors.white;
    final still = MediaQuery.disableAnimationsOf(context);
    final tile = AnimatedContainer(
      duration: still ? Duration.zero : const Duration(milliseconds: 300),
      curve: const _FourSteps(),
      height: 104,
      padding: const EdgeInsets.fromLTRB(14, 8, 2, 12),
      decoration: BoxDecoration(
        color: lit ? AppColors.yellow : AppColors.black,
        border: Border.all(
          color: lit ? AppColors.yellow : AppColors.tileBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      liveRegion: onTap == null,
                      child: Text(
                        value,
                        style: AppTextStyles.bigValue.copyWith(color: ink),
                      ),
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppTextStyles.label.copyWith(
                  height: 18 / 14,
                  color: lit ? AppColors.black : AppColors.greySoft,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap case final onTap?) {
      return TapTarget(
        semanticLabel: on == null ? '$label, $value' : label,
        toggled: on,
        onActivate: onTap,
        child: tile,
      );
    }
    return tile;
  }
}

/// Jumps in four steps instead of fading smoothly.
class _FourSteps extends Curve {
  const _FourSteps();

  @override
  double transformInternal(double t) => (t * 4).floor() / 4;
}
