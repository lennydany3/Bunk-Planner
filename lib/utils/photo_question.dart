/// What a person has to look at in a week that was read from a photo. Pure.
library;

import 'dates.dart';
import 'printed_times.dart';

/// A place in the grid. The row counts from 0.
typedef GridCell = ({int weekday, int row});

enum AskAbout {
  /// The days are not in the photo.
  days,

  /// The time of one class.
  time,

  /// One cell of the grid.
  cell,

  /// Two texts for the same cell.
  clash,

  /// Whether a lab belongs to its subject.
  lab,

  /// Whether a library hour or similar counts.
  counts,

  /// A code that is not in the subject list.
  unlisted,

  /// Something that has no place in the grid.
  leftOut,

  /// A subject with more or fewer hours than printed.
  hours,
}

/// What the second button does.
enum SecondButton { none, answer, pickSubject, changeTimes, tapGrid }

/// One doubt, with two buttons.
class PhotoQuestion {
  const PhotoQuestion({
    required this.about,
    this.title,
    required this.text,
    required this.yes,
    this.no = 'Change it',
    this.second = SecondButton.answer,
    this.cells = const [],
    this.subjectId,
    this.otherId,
    this.row,
    this.days = const [],
    this.shift = 0,
  });

  final AskAbout about;

  /// Null to show the day and time of the first of [cells].
  final String? title;
  final String text;
  final String yes;
  final String no;
  final SecondButton second;
  final List<GridCell> cells;
  final int? subjectId;

  /// The subject for the second button.
  final int? otherId;

  /// The class of the day, for a question about its time.
  final int? row;

  /// The printed days, null where there is none, and how often the guess was
  /// moved on.
  final List<int?> days;
  final int shift;

  PhotoQuestion on(List<GridCell> cells) => PhotoQuestion(
    about: about,
    title: title,
    text: text,
    yes: yes,
    no: no,
    second: second,
    cells: cells,
    subjectId: subjectId,
    otherId: otherId,
    row: row,
    days: days,
    shift: shift,
  );
}

/// A weekday for every row. Rows without a day get the free ones in order,
/// moved on by [shift].
List<int> daysOfRows(List<int?> printed, int shift) {
  final free = [
    for (var day = DateTime.monday; day <= DateTime.saturday; day++)
      if (!printed.contains(day)) day,
  ];
  final missing = printed.where((d) => d == null).length;
  final starts = free.length - missing + 1;
  var next = starts <= 1 ? 0 : shift % starts;
  return [for (final day in printed) day ?? free[next++]];
}

/// Null if every row has its day.
PhotoQuestion? askAboutDays(List<int?> printed, [int shift = 0]) {
  final first = printed.indexOf(null);
  if (first < 0) return null;
  final day = nameOfWeekday(daysOfRows(printed, shift)[first]);
  final isAll = printed.every((d) => d == null);
  // With six rows, or no free day, there is nothing to move.
  final canMove = isAll
      ? printed.length < DateTime.saturday
      : printed.length < DateTime.saturday &&
            daysOfRows(printed, shift + 1)[first] !=
                daysOfRows(printed, shift)[first];
  return PhotoQuestion(
    about: AskAbout.days,
    title: 'Row ${first + 1}, $day',
    text: isAll
        ? 'The day names are cut off. Is the first row $day?'
        : 'Some day names are cut off. Is row ${first + 1} $day?',
    yes: 'Yes, $day',
    second: canMove ? SecondButton.answer : SecondButton.none,
    days: printed,
    shift: shift,
  );
}

/// For times that make no sense as [printed], and classes of an odd length.
List<PhotoQuestion> askAboutTimes(
  List<ReadPeriod> periods,
  List<(String, String)> printed,
) => [
  for (final (i, (:period, :isPrinted)) in periods.indexed)
    if (!isPrinted ||
        period.length < shortestClass ||
        period.length > longestClass)
      PhotoQuestion(
        about: AskAbout.time,
        title:
            'Class ${i + 1}, ${clockTime(period.startMinute)} to '
            '${clockTime(period.endMinute)}',
        text: isPrinted
            ? 'That is ${period.length} minutes long. Is it right?'
            : 'The photo says "${printed[i].$1} to ${printed[i].$2}". '
                  'Is this time right?',
        yes: 'Yes, it is',
        second: SecondButton.changeTimes,
        row: i,
      ),
];
