/// A week that was read from a photo, with everything that a person still has
/// to look at. Pure, without storage.
library;

import '../models/subject.dart';
import '../models/week_class.dart';
import 'photo_question.dart';
import 'subject_code.dart';
import 'week_draft.dart';

class PhotoWeek {
  const PhotoWeek({
    required this.draft,
    this.asked = const [],
    this.printedHours = const {},
    this.className = '',
  });

  final WeekDraft draft;

  /// Questions from the photo. See [questions] for all of them.
  final List<PhotoQuestion> asked;

  /// Hours a week from the subject list, by subject id.
  final Map<int, int> printedHours;
  final String className;

  /// All that is left to look at. The hours follow from the grid, so a
  /// correction there answers them.
  List<PhotoQuestion> questionsFor(String Function(int id) codeOf) => [
    ...asked,
    for (final MapEntry(key: id, value: printed) in printedHours.entries)
      if (_hoursOf(id) case final found when found != printed)
        PhotoQuestion(
          about: AskAbout.hours,
          title: codeOf(id),
          text:
              '${codeOf(id)} should be $printed '
              '${printed == 1 ? 'hour' : 'hours'} a week. I found $found.',
          yes: 'That is right',
          second: SecondButton.tapGrid,
          subjectId: id,
        ),
  ];

  int _hoursOf(int id) => draft.classes
      .where((c) => c.subjectId == id)
      .fold(0, (sum, c) => sum + c.hours);

  /// The first button: it is right as it is.
  PhotoWeek accept(PhotoQuestion q) => q.about == AskAbout.hours
      ? _copy(hours: {...printedHours}..remove(q.subjectId))
      : _without(q);

  /// The second button of a question with [SecondButton.answer].
  PhotoWeek decline(PhotoQuestion q) => switch (q.about) {
    AskAbout.days => _moveDays(q),
    AskAbout.lab => _splitLab(q),
    AskAbout.counts || AskAbout.unlisted => _leaveOut(q.subjectId!),
    AskAbout.clash => _without(q)._set(q.cells.first, q.otherId!),
    _ => _without(q),
  };

  /// After someone changed the grid. What they changed needs no question any
  /// more.
  PhotoWeek withDraft(WeekDraft next) {
    bool isOpen(PhotoQuestion q) {
      switch (q.about) {
        case AskAbout.cell || AskAbout.clash:
          return _look(draft, q.cells.first) == _look(next, q.cells.first);
        case AskAbout.time:
          final row = q.row!;
          return next.periods.length == draft.periods.length &&
              next.periods[row] == draft.periods[row];
        case AskAbout.lab:
          return q.cells.any((c) => _subjectAt(next, c) == q.subjectId);
        case AskAbout.counts || AskAbout.unlisted:
          return next.classes.any((c) => c.subjectId == q.subjectId);
        case AskAbout.days || AskAbout.leftOut || AskAbout.hours:
          return true;
      }
    }

    return _copy(draft: next, asked: asked.where(isOpen).toList());
  }

  /// Someone looked at [cell] and left it as it is.
  PhotoWeek settle(GridCell cell) => _copy(
    asked: [
      for (final q in asked)
        if (!(q.about == AskAbout.cell || q.about == AskAbout.clash) ||
            q.cells.first != cell)
          q,
    ],
  );

  static (int?, int?, int?) _look(WeekDraft draft, GridCell cell) {
    if (cell.row >= draft.periods.length) return (null, null, null);
    final placed = draft.at(cell.weekday, cell.row);
    return (placed?.item.subjectId, placed?.first, placed?.last);
  }

  static int? _subjectAt(WeekDraft draft, GridCell cell) =>
      _look(draft, cell).$1;

  PhotoWeek _set(GridCell cell, int subjectId) {
    final old = draft.at(cell.weekday, cell.row)?.item;
    return old == null
        ? this
        : _copy(draft: draft.replace(old, old.copyWith(subjectId: subjectId)));
  }

  PhotoWeek _without(PhotoQuestion q) =>
      _copy(asked: asked.where((a) => a != q).toList());

  PhotoWeek _moveDays(PhotoQuestion q) {
    final from = daysOfRows(q.days, q.shift);
    final next = askAboutDays(q.days, q.shift + 1)!;
    final to = daysOfRows(q.days, next.shift);
    final move = {for (final (i, day) in from.indexed) day: to[i]};
    return _copy(
      draft: WeekDraft(
        periods: draft.periods,
        newSubjects: draft.newSubjects,
        classes: [
          for (final c in draft.classes)
            WeekClass(
              subjectId: c.subjectId,
              weekday: move[c.weekday] ?? c.weekday,
              startMinute: c.startMinute,
              endMinute: c.endMinute,
              hours: c.hours,
            ),
        ],
      ),
      asked: [
        for (final a in asked)
          if (a == q)
            next
          else
            a.on([
              for (final c in a.cells)
                (weekday: move[c.weekday] ?? c.weekday, row: c.row),
            ]),
      ],
    );
  }

  PhotoWeek _splitLab(PhotoQuestion q) {
    final id = nextNewId(draft.newSubjects);
    final lab = Subject(id: id, name: q.title!, code: '');
    var next = _without(q)._copy(
      draft: WeekDraft(
        periods: draft.periods,
        classes: draft.classes,
        showSaturday: draft.showSaturday,
        newSubjects: [
          ...draft.newSubjects,
          Subject(
            id: id,
            name: lab.name,
            code: uniqueCode(
              shortCode(lab.name, lab.name),
              draft.newSubjects.map((s) => s.code),
            ),
          ),
        ],
      ),
      // The printed hours were for both together.
      hours: {...printedHours}..remove(q.subjectId),
    );
    for (final cell in q.cells) {
      if (_subjectAt(next.draft, cell) == q.subjectId) {
        next = next._set(cell, id);
      }
    }
    return next;
  }

  PhotoWeek _leaveOut(int id) => PhotoWeek(
    className: className,
    printedHours: {...printedHours}..remove(id),
    draft: WeekDraft(
      periods: draft.periods,
      classes: [
        for (final c in draft.classes)
          if (c.subjectId != id) c,
      ],
      newSubjects: [
        for (final s in draft.newSubjects)
          if (s.id != id) s,
      ],
      showSaturday: draft.showSaturday,
    ),
    asked: [
      for (final q in asked)
        if (q.subjectId != id) q,
    ],
  );

  PhotoWeek _copy({
    WeekDraft? draft,
    List<PhotoQuestion>? asked,
    Map<int, int>? hours,
  }) => PhotoWeek(
    draft: draft ?? this.draft,
    asked: asked ?? this.asked,
    printedHours: hours ?? printedHours,
    className: className,
  );
}

/// A free id for a subject that is not saved yet.
int nextNewId(List<Subject> newSubjects) =>
    newSubjects.fold(0, (low, s) => s.id < low ? s.id : low) - 1;

/// [printed] without spaces if it is short enough, or one made from [name].
/// "PE-2" becomes PE.
String shortCode(String printed, String name) {
  final code = printed.replaceAll(RegExp(r'\s'), '');
  if (code.isNotEmpty && code.length <= longestCode) return code;
  return makeCode(name);
}
