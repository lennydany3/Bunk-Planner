import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../config/app_routes.dart';
import '../../models/reader_problem.dart';
import '../../providers/photo_reader.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/dot_tone.dart';
import '../../utils/dot_scene.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_page.dart';
import '../../widgets/dot_picture.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import 'widgets/problem_actions.dart';
import 'widgets/reading_steps.dart';

/// Waits for the photo to be read, and says what went wrong.
class ReadingPhotoScreen extends StatefulWidget {
  const ReadingPhotoScreen({super.key});

  @override
  State<ReadingPhotoScreen> createState() => _ReadingPhotoScreenState();
}

class _ReadingPhotoScreenState extends State<ReadingPhotoScreen> {
  late final PhotoReader _reader = context.read();
  bool _hasLeft = false;

  @override
  void initState() {
    super.initState();
    _reader.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reader.read());
  }

  @override
  void dispose() {
    _reader.removeListener(_changed);
    super.dispose();
  }

  /// The picture breaks up into the next page.
  void _changed() {
    if (_reader.step != ReadingStep.done || _hasLeft || !mounted) return;
    _hasLeft = true;
    Navigator.of(context).pushReplacementNamed(
      _reader.choices.isEmpty
          ? AppRoutes.checkTimetable
          : AppRoutes.pickElective,
    );
  }

  void _leave() {
    _hasLeft = true;
    _reader.cancel();
    Navigator.of(context).pop();
  }

  void _typeIn() {
    _hasLeft = true;
    _reader.cancel();
    Navigator.of(context)
        .pushReplacementNamed(AppRoutes.classTimes, arguments: true);
  }

  Future<void> _signIn() async {
    await Navigator.of(context).pushNamed(AppRoutes.photoSignIn);
    if (mounted) await _reader.read();
  }

  static String _words(ReaderProblem problem, int seconds) => switch (problem) {
    ReaderProblem.noInternet => "No internet, so I can't read it.",
    ReaderProblem.signIn => 'You are signed out. Sign in and try again.',
    ReaderProblem.busy =>
      'Lots of people are reading timetables. Try again '
          '${seconds > 0 ? 'in $seconds seconds' : 'now'}.',
    ReaderProblem.dailyLimit => "That's all the photo reading for today.",
    ReaderProblem.unreadable =>
      "I can't read this one. Try a flatter, brighter photo.",
    ReaderProblem.notATimetable => "That doesn't look like a timetable.",
    ReaderProblem.down => "The reader isn't answering.",
  };

  @override
  Widget build(BuildContext context) {
    final reader = context.watch<PhotoReader>();
    final problem = reader.problem;
    final picture = reader.picture;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_hasLeft) _leave();
      },
      child: AppPage(
        child: PageFrame(
          headline: Headline(
            'Reading your photo,',
            problem == null ? 'hold on.' : 'no luck yet.',
          ),
          picture: DotPicture(
            scene: picture == null ? const TextScene('') : PhotoScene(picture),
            tone: DotTone.go,
            eatenEdge: false,
            semanticLabel: 'Your photo',
          ),
          contentGap: 27,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                // Not every second of the countdown.
                liveRegion: problem != null && problem != ReaderProblem.busy,
                child: Text(
                  problem == null
                      ? "The photo goes to an AI that reads the table. We "
                            "don't keep it."
                      : _words(problem, reader.secondsLeft),
                  style: AppTextStyles.bodySmall,
                ),
              ),
              if (problem == null) ...[
                const SizedBox(height: 28),
                ReadingSteps(step: reader.step),
              ],
            ],
          ),
          bottom: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 34),
            child: problem == null
                ? SizedBox(
                    width: double.infinity,
                    child: AppButton.outlined('Cancel', onPressed: _leave),
                  )
                : ProblemActions(
                    problem: problem,
                    secondsLeft: reader.secondsLeft,
                    onAgain: reader.read,
                    onNewPhoto: _leave,
                    onSignIn: _signIn,
                    onTypeIn: _typeIn,
                  ),
          ),
        ),
      ),
    );
  }
}
