import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../config/sample_qr.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/line_row.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/text_action.dart';

class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key, required this.backTo});

  /// Name of the page this was opened from.
  final String backTo;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  static const _steps = [
    'They point their camera here',
    'Your timetable opens for them',
    'Your attendance stays private',
  ];

  /// The code builds itself out of the road picture a moment after opening.
  bool _showCode = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(milliseconds: 650),
      () => setState(() => _showCode = true),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: PageFrame(
        topLeft: TextAction.back(
          widget.backTo,
          onTap: () => Navigator.of(context).pop(),
        ),
        headline: const Headline('Hold this up,', 'class is set.'),
        headlineGap: 8,
        picture: DotPicture(
          scene:
              kDebugMode &&
                  _showCode // Phase 7 adds the real code.
              ? const QrScene(sampleQrRows)
              : const ClipScene(DotClip.road),
          tone: DotTone.skip,
          eatenEdge: false,
          semanticLabel: 'QR code for this timetable',
        ),
        pictureShape: 390 / 411,
        smallestPicture: 240, // Smaller codes are hard to scan.
        contentGap: 11,
        content: DecoratedBox(
          decoration: const BoxDecoration(border: Border(top: LineRow.line)),
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Column(
              children: [
                for (final (i, step) in _steps.indexed)
                  LineRow(
                    height: 53,
                    leading: '0${i + 1}',
                    leadingStyle: AppTextStyles.label.copyWith(
                      color: AppColors.yellow,
                    ),
                    title: step,
                    titleStyle: AppTextStyles.step,
                    fitTitle: true,
                  ),
              ],
            ),
          ),
        ),
        bottom: Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 28),
          // Sharing arrives in Phase 7.
          child: AppButton('Send to class group', onPressed: () {}),
        ),
      ),
    );
  }
}
