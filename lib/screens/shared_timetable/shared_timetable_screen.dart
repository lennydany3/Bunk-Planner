import 'package:flutter/widgets.dart';

import '../../models/shared_timetable.dart';
import '../../widgets/app_page.dart';
import '../../widgets/headline.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/timetable_picture.dart';

/// The only page of the website: the timetable that is in the link.
class SharedTimetableScreen extends StatelessWidget {
  const SharedTimetableScreen({
    super.key,
    required this.timetable,
    required this.today,
  });

  /// Null for a link that is cut off or has nothing in it.
  final SharedTimetable? timetable;
  final int today;

  @override
  Widget build(BuildContext context) => AppPage(
    child: switch (timetable) {
      null => const Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: PageFrame.sideMargin,
            vertical: 28,
          ),
          child: Headline('This link is broken,', 'ask for a new one.'),
        ),
      ),
      final timetable => SingleChildScrollView(
        child: TimetablePicture(timetable: timetable, today: today),
      ),
    },
  );
}
