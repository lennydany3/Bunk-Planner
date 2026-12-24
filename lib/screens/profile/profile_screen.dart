import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../providers/attendance_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';
import 'widgets/grid_legend.dart';
import 'widgets/profile_tiles.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.isOpen});

  /// The semester builds itself each time the tab opens.
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final data = attendance.data;
    final total = attendance.total;
    final missed = total.held - total.attended;
    return PageFrame(
      topLeft: Text(
        [data.personName, data.className].where((s) => s.isNotEmpty).join(', '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.label.copyWith(color: AppColors.greyText),
      ),
      topRight: TextAction(
        'More',
        underlined: true,
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.profileMore),
      ),
      headline: Headline('${total.attended} hours in,', '$missed missed.'),
      picture: DotPicture(
        scene: isOpen
            ? SemesterScene(
                attended: total.attended,
                held: total.held,
                total: data.semesterHours,
              )
            : const TextScene(''),
        tone: DotTone.skip,
        eatenEdge: false,
        semanticLabel:
            'Your semester: ${total.attended} hours attended, $missed missed',
      ),
      contentGap: 9,
      content: Column(
        children: [
          GridLegend(percent: total.percentLabel),
          const SizedBox(height: 16),
          const ProfileTiles(),
        ],
      ),
      bottom: const SizedBox(height: 10),
    );
  }
}
