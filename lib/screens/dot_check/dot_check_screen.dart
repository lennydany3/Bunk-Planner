import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../config/sample_qr.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/pixel_tab_bar.dart';
import '../../widgets/slide_bar.dart';
import 'widgets/all_clips.dart';
import 'widgets/check_button.dart';
import 'widgets/frame_report.dart';

/// Temporary page to judge the dot effects on a real phone.
class DotCheckScreen extends StatefulWidget {
  const DotCheckScreen({super.key});

  @override
  State<DotCheckScreen> createState() => _DotCheckScreenState();
}

class _DotCheckScreenState extends State<DotCheckScreen> {
  static final _scenes = <String, DotScene>{
    for (final clip in DotClip.values) clip.name: ClipScene(clip),
    '75%': const TextScene('75%'),
    '3': const TextScene('3'),
    'semester': const SemesterScene(attended: 179, held: 223, total: 320),
    'QR': const QrScene(sampleQrRows),
  };
  static const _testSteps = 14;

  final _report = FrameReport();
  Timer? _test;
  String _scene = DotClip.road.name;
  DotTone _tone = DotTone.skip;
  int _tab = 0;
  int _slides = 0;
  bool _still = false;
  bool _showAll = false;
  String _message = '';

  /// Changes picture, colour and tab over and over, then counts slow frames.
  void _runTest() {
    if (_test != null) return;
    final rate = View.of(context).display.refreshRate;
    setState(() {
      _showAll = false;
      _still = false;
      _message = 'Testing for 13 seconds...';
    });
    _report.start();
    final names = _scenes.keys.toList();
    _test = Timer.periodic(const Duration(milliseconds: 950), (timer) {
      if (timer.tick >= _testSteps) {
        timer.cancel();
        _test = null;
        _report.stop();
        setState(() => _message = _report.describe(rate));
        return;
      }
      setState(() {
        _scene = names[timer.tick % names.length];
        _tone = DotTone.values[timer.tick % 2];
        _tab = timer.tick % 4;
      });
    });
  }

  @override
  void dispose() {
    _test?.cancel();
    _report.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        disableAnimations: _still || media.disableAnimations,
      ),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _showAll
                    ? const AllClips()
                    : ListView(
                        children: [
                          AspectRatio(
                            aspectRatio: _scene == 'QR' ? 390 / 411 : 390 / 321,
                            child: DotPicture(
                              scene: _scenes[_scene]!,
                              tone: _tone,
                              eatenEdge: _scenes[_scene] is ClipScene,
                              semanticLabel: _scene,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final name in _scenes.keys)
                                  CheckButton(
                                    name,
                                    selected: name == _scene,
                                    onTap: () => setState(() => _scene = name),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _message.isEmpty ? 'Slides done: $_slides' : _message,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.greyText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        CheckButton(
                          'colour',
                          onTap: () => setState(
                            () => _tone = _tone == DotTone.skip
                                ? DotTone.go
                                : DotTone.skip,
                          ),
                        ),
                        CheckButton(
                          'still',
                          selected: _still,
                          onTap: () => setState(() => _still = !_still),
                        ),
                        CheckButton(
                          'all',
                          selected: _showAll,
                          onTap: () => setState(() => _showAll = !_showAll),
                        ),
                        CheckButton('test', onTap: _runTest),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SlideBar(
                      label: _tone == DotTone.skip
                          ? 'Slide to skip'
                          : 'Slide to skip anyway',
                      tone: _tone,
                      onSlid: () => setState(() {
                        _slides++;
                        _message = '';
                      }),
                    ),
                    const SizedBox(height: 10),
                    PixelTabBar(
                      index: _tab,
                      tone: _tone,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
