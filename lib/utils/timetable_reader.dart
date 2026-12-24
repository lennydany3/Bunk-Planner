/// From what a photo says to a week of classes. Pure functions. Whatever is
/// not certain becomes a question, and nothing is dropped in silence.
library;

import '../models/photo_reading.dart';
import '../models/subject.dart';
import '../models/week_class.dart';
import 'dates.dart';
import 'photo_question.dart';
import 'photo_week.dart';
import 'printed_subjects.dart';
import 'printed_times.dart';
import 'week_draft.dart';
import 'week_subjects.dart';

/// [picks] has the option for each code of [choicesOf], or null for none of
/// them. Subjects that are already in the app keep their id.
PhotoWeek readTimetable(
  PhotoReading reading, {
  Map<String, String?> picks = const {},
  List<Subject> existing = const [],
}) => _Reader(reading, picks, existing).read();

const _dayNames = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'];

int? _weekday(String? name) {
  if (name == null || name.length < 3) return null;
  final i = _dayNames.indexOf(name.substring(0, 3).toLowerCase());
  return i < 0 ? null : i + 1;
}

class _Reader {
  _Reader(this.reading, this.picks, this.existing);

  static const _mostRows = 6;

  final PhotoReading reading;
  final Map<String, String?> picks;
  final List<Subject> existing;

  late final _list = PrintedSubjects(reading);
  late final _periods = readPeriods(reading.periods);
  late final _rows = reading.days.take(_mostRows).toList();
  late final List<int?> _printedDays = _readDays();
  late final _days = daysOfRows(_printedDays, 0);

  late final _subjects = WeekSubjects(
    existing: existing,
    hasList: _list.isNotEmpty,
  );
  final _classes = <GridCell, WeekClass>{};
  final _taken = <GridCell, GridCell>{};
  final _pickedNone = <GridCell>{};

  /// Texts for cells that need a look, in the order of the week.
  final _doubts = <GridCell, String>{};
  final _clashes = <PhotoQuestion>[];
  final _leftOut = <PhotoQuestion>[];
  final _labs = <String, ({int id, String title, List<GridCell> cells})>{};
  final _cellsOf = <int, List<GridCell>>{};

  PhotoWeek read() {
    for (final (i, row) in _rows.indexed) {
      for (final cell in row.cells) {
        _place(_days[i], cell);
      }
    }
    _addSubjectsWithoutClasses();
    _readUnsure();
    _askAboutLongClasses();
    _askAboutRest();
    return PhotoWeek(
      className: reading.className,
      printedHours: _subjects.hours,
      draft: WeekDraft(
        periods: [for (final p in _periods) p.period],
        classes: _classes.values.toList(),
        newSubjects: _subjects.added,
      ),
      asked: [
        ?askAboutDays(_printedDays),
        ...askAboutTimes(_periods, reading.periods),
        ..._cellQuestions(),
        ..._clashes,
        for (final lab in _labs.values)
          PhotoQuestion(
            about: AskAbout.lab,
            title: lab.title,
            text: 'Count ${lab.title} with ${_subjects.codes[lab.id]}?',
            yes: 'Yes, together',
            no: 'Keep apart',
            cells: lab.cells,
            subjectId: lab.id,
          ),
        for (final id in _subjects.unlisted)
          PhotoQuestion(
            about: AskAbout.unlisted,
            title: _subjects.codes[id],
            text: '${_subjects.codes[id]} is not in the subject list. Keep it?',
            yes: 'Yes, keep it',
            no: 'Leave it out',
            subjectId: id,
          ),
        for (final id in _subjects.mayNotCountIds)
          PhotoQuestion(
            about: AskAbout.counts,
            title: _subjects.codes[id],
            text: 'Does ${_subjects.codes[id]} count for attendance?',
            yes: 'Yes, it counts',
            no: 'Leave it out',
            subjectId: id,
          ),
        ..._leftOut,
      ],
    );
  }

  List<int?> _readDays() {
    final result = <int?>[];
    for (final row in _rows) {
      final day = _weekday(row.name);
      result.add(result.contains(day) ? null : day);
    }
    return result;
  }

  // Cells.

  void _place(int weekday, ReadCell cell) {
    if (isNoClass(cell.text)) return;
    final found = _list.find(cell.text);
    final start = (weekday: weekday, row: cell.first - 1);
    final code = found.subject.code;
    final isPicked = found.subject.isChoice && picks.containsKey(code);
    if (isPicked && picks[code] == null) {
      _pickedNone.add(start);
      return;
    }
    final id = _subjects.idFor(found.subject, isPicked ? picks[code] : null);
    if (start.row < 0 || start.row >= _periods.length || cell.count < 1) {
      final day = _dayOf(weekday);
      _leaveOut(
        '$day, class ${cell.first}',
        '${cell.text} has no time in the photo, so it is not in the grid.',
      );
      return;
    }
    final wanted = start.row + cell.count - 1;
    var last = wanted.clamp(start.row, _periods.length - 1);
    for (var row = start.row; row <= last; row++) {
      final other = _taken[(weekday: weekday, row: row)];
      if (other == null) continue;
      if (row > start.row) {
        last = row - 1;
        _doubts[start] = 'It overlaps with the next class.';
        break;
      }
      _askAboutClash(other, id, cell.text);
      return;
    }
    if (last < wanted && !_doubts.containsKey(start)) {
      _doubts[start] = 'It goes on after the last time in the photo.';
    }
    for (var row = start.row; row <= last; row++) {
      _taken[(weekday: weekday, row: row)] = start;
    }
    _classes[start] = WeekClass(
      subjectId: id,
      weekday: weekday,
      startMinute: _periods[start.row].period.startMinute,
      endMinute: _periods[last].period.endMinute,
      hours: last - start.row + 1,
    );
    (_cellsOf[id] ??= []).add(start);
    if (found.lab case final lab?) {
      (_labs[lab] ??= (id: id, title: lab, cells: [])).cells.add(start);
    }
    if (found.isGuess) _doubts[start] = 'It only says "${cell.text}".';
  }

  void _askAboutClash(GridCell other, int id, String text) {
    final there = _classes[other]!.subjectId;
    if (there == id) return; // The same class twice.
    final code = _subjects.codes[there]!;
    _clashes.add(
      PhotoQuestion(
        about: AskAbout.clash,
        text: 'The photo also says $text here. Keep $code?',
        yes: 'Keep $code',
        no: 'Use ${_subjects.codes[id]}',
        cells: [other],
        otherId: id,
      ),
    );
  }

  /// They are in the list, so the hours question will show that no class was
  /// found.
  void _addSubjectsWithoutClasses() {
    for (final subject in _list.listed) {
      if (!subject.isChoice && !isNoClass(subject.code)) {
        _subjects.idFor(subject, null);
      }
    }
  }

  // Questions.

  void _readUnsure() {
    for (final (:day, :period, :reason) in reading.unsure) {
      final weekday = _dayOfUnsure(day);
      final cell = weekday == null ? null : (weekday: weekday, row: period - 1);
      final why = _why(reason);
      if (cell == null || cell.row < 0 || cell.row >= _periods.length) {
        _leaveOut(
          weekday == null
              ? 'Class $period'
              : '${_dayOf(weekday)}, class $period',
          '$why It has no place in the grid.',
        );
      } else if (!_pickedNone.contains(cell)) {
        _doubts[_taken[cell] ?? cell] = why;
      }
    }
  }

  int? _dayOfUnsure(String text) {
    final row = int.tryParse(
      text.replaceAll(RegExp(r'^row\s*', caseSensitive: false), ''),
    );
    if (row != null) {
      return row < 1 || row > _days.length ? null : _days[row - 1];
    }
    final day = _weekday(text);
    return _days.contains(day) ? day : null;
  }

  static String _why(String reason) {
    final text = reason.toLowerCase();
    if (text.contains('cut')) return 'The photo is cut off here.';
    if (text.contains('blur')) return 'The photo is blurred here.';
    return 'This is hard to read.';
  }

  void _askAboutLongClasses() {
    for (final MapEntry(key: cell, value: c) in _classes.entries) {
      if (c.hours > 1 && c.endMinute - c.startMinute > longestClass) {
        _doubts.putIfAbsent(cell, () => 'This is a very long class.');
      }
    }
  }

  void _askAboutRest() {
    // One look at the cell is enough for a code that is only there.
    _subjects.unlisted.removeWhere(
      (id) => (_cellsOf[id] ?? const []).every(_doubts.containsKey),
    );
    _subjects.mayNotCountIds.removeWhere((id) => !_cellsOf.containsKey(id));
    if (reading.periods.length > _periods.length) {
      _leaveOut('Class times', 'There are more class times than fit in a day.');
    }
    if (reading.days.length > _mostRows) {
      _leaveOut(
        'Row ${_mostRows + 1}',
        'I found ${reading.days.length} days. Only the first $_mostRows are '
            'in the grid.',
      );
    }
    if (reading.unusable > 0) {
      _leaveOut(
        'The whole table',
        'Some parts did not come through. Compare the grid with your photo.',
      );
    }
  }

  void _leaveOut(String title, String text) => _leftOut.add(
    PhotoQuestion(
      about: AskAbout.leftOut,
      title: title,
      text: text,
      yes: 'I checked it',
      no: 'Change times',
      second: SecondButton.changeTimes,
    ),
  );

  List<PhotoQuestion> _cellQuestions() {
    final cells = _doubts.keys.toList()
      ..sort((a, b) {
        final day = a.weekday.compareTo(b.weekday);
        return day != 0 ? day : a.row.compareTo(b.row);
      });
    return [
      for (final cell in cells)
        if (_classes[cell] case final c?)
          _cellQuestion(
            cell,
            'Is this ${_subjects.codes[c.subjectId]}?',
            'Yes, ${_subjects.codes[c.subjectId]}',
          )
        else
          _cellQuestion(cell, 'Is this free?', 'Yes, free'),
    ];
  }

  PhotoQuestion _cellQuestion(GridCell cell, String ask, String yes) =>
      PhotoQuestion(
        about: AskAbout.cell,
        text: '${_doubts[cell]} $ask',
        yes: yes,
        second: SecondButton.pickSubject,
        cells: [cell],
      );

  static String _dayOf(int weekday) => shortNameOfWeekday(weekday);
}
