import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../models/shared_timetable.dart';
import '../../providers/timetable_sharing.dart';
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
import '../../widgets/timetable_picture.dart';
import 'widgets/take_picture.dart';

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

  // Nothing on this page changes the timetable.
  late final TimetableSharing _sharing = context.read();
  late final SharedTimetable? _timetable = _sharing.timetable;
  late final List<String>? _code = switch (_timetable) {
    null => null,
    final timetable => _sharing.qrRows(timetable),
  };

  bool _imageFailed = false;
  bool _linkFailed = false;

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

  Future<void> _sendImage(SharedTimetable timetable) async {
    final worked = await _sharing.sendImage(
      () => takePicture(context, TimetablePicture(timetable: timetable)),
    );
    if (mounted) setState(() => _imageFailed = !worked);
  }

  Future<void> _sendLink(SharedTimetable timetable) async {
    final worked = await _sharing.sendLink(timetable);
    if (mounted) setState(() => _linkFailed = !worked);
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
          scene: switch (_code) {
            final code? when _showCode => QrScene(code),
            _ => const ClipScene(DotClip.road),
          },
          tone: DotTone.skip,
          eatenEdge: false,
          semanticLabel: _code == null
              ? DotClip.road.description
              : 'QR code for this timetable',
        ),
        pictureShape: 390 / 411,
        smallestPicture: 320, // Smaller codes are hard to scan.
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
          child: switch (_timetable) {
            null => const SizedBox(
              width: double.infinity,
              child: AppButton.waiting('Add classes first'),
            ),
            final timetable => Row(
              spacing: 8,
              children: [
                Expanded(
                  child: AppButton(
                    _imageFailed ? 'Try image again' : 'Send image',
                    onPressed: () => _sendImage(timetable),
                  ),
                ),
                Expanded(
                  child: AppButton.outlined(
                    _linkFailed ? 'Try link again' : 'Send link',
                    onPressed: () => _sendLink(timetable),
                  ),
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}
