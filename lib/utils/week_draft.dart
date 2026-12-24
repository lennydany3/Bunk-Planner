/// A week of classes while it is being filled in. Pure, without storage.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/class_slot.dart';
import '../models/period.dart';
import '../models/subject.dart';
import '../models/week_class.dart';
import 'day_periods.dart';

/// A class and the rows it covers in the grid.
typedef PlacedClass = ({WeekClass item, int first, int last});

class WeekDraft {
  WeekDraft({
    required this.periods,
    this.classes = const [],
    this.newSubjects = const [],
    bool showSaturday = false,
  }) : showSaturday =
           showSaturday || classes.any((c) => c.weekday == DateTime.saturday);

  /// The timetable as it is saved.
  factory WeekDraft.of({
    required List<ClassSlot> slots,
    required List<Period> periods,
  }) => WeekDraft(
    periods: periods.isNotEmpty
        ? periods
        : slots.isEmpty
        ? const DayTimes().periods
        : periodsFromClasses(
            slots.map(
              (s) => (
                startMinute: s.startMinute,
                endMinute: s.endMinute,
                hours: s.hours,
              ),
            ),
          ),
    classes: slots.map(WeekClass.of).toList(),
  );

  final List<Period> periods;
  final List<WeekClass> classes;

  /// Not saved yet. Their ids are below zero.
  final List<Subject> newSubjects;
  final bool showSaturday;

  int get dayCount => showSaturday ? 6 : 5;

  /// Classes that sit exactly on the rows of the grid.
  late final List<PlacedClass> placed = _place();

  /// All others. They keep their own times.
  late final List<WeekClass> atOtherTimes = () {
    final left = [...classes];
    for (final p in placed) {
      left.remove(p.item);
    }
    return left..sort((a, b) {
      final day = a.weekday.compareTo(b.weekday);
      return day != 0 ? day : a.startMinute.compareTo(b.startMinute);
    });
  }();

  List<PlacedClass> _place() {
    final result = <PlacedClass>[];
    for (final c in classes) {
      if (c.weekday > DateTime.saturday) continue;
      final rows = _rowsOf(c);
      if (rows == null) continue;
      final (first, last) = rows;
      final taken = result.any(
        (p) =>
            p.item.weekday == c.weekday && p.first <= last && first <= p.last,
      );
      if (!taken) result.add((item: c, first: first, last: last));
    }
    return result;
  }

  (int, int)? _rowsOf(WeekClass c) {
    final first = periods.indexWhere((p) => p.startMinute == c.startMinute);
    final last = periods.indexWhere((p) => p.endMinute == c.endMinute);
    return first < 0 || last < first ? null : (first, last);
  }

  PlacedClass? at(int weekday, int row) {
    for (final p in placed) {
      if (p.item.weekday == weekday && p.first <= row && row <= p.last) {
        return p;
      }
    }
    return null;
  }

  /// A class at its own time that is in the way of this cell.
  WeekClass? inTheWay(int weekday, int row) {
    final period = periods[row];
    for (final c in atOtherTimes) {
      if (c.weekday == weekday &&
          c.overlaps(period.startMinute, period.endMinute)) {
        return c;
      }
    }
    return null;
  }

  /// Whether there is a break between [row] and the next one.
  bool hasBreakAfter(int row) =>
      row + 1 < periods.length &&
      periods[row].endMinute < periods[row + 1].startMinute;

  /// Fills, clears or replaces one cell.
  WeekDraft tap(int weekday, int row, int subjectId) {
    if (inTheWay(weekday, row) != null) return this;
    final old = at(weekday, row)?.item;
    if (old == null) {
      return _withClasses([...classes, _on(weekday, row, row, subjectId)]);
    }
    if (old.subjectId == subjectId) return replace(old, null);
    return replace(old, old.copyWith(subjectId: subjectId));
  }

  /// One long class from [from] down to [to], or to the next break. A class
  /// that is already there grows.
  WeekDraft join(int weekday, int from, int to, int subjectId) {
    if (inTheWay(weekday, from) != null) return this;
    final start = at(weekday, from);
    final first = start?.first ?? from;
    var last = start?.last ?? from;
    while (last < to &&
        last + 1 < periods.length &&
        !hasBreakAfter(last) &&
        inTheWay(weekday, last + 1) == null) {
      last++;
    }
    if (start != null && last == start.last) return this;
    final covered = {
      for (final p in placed)
        if (p.item.weekday == weekday && p.first <= last && first <= p.last)
          p.item,
    };
    return _withClasses([
      for (final c in classes)
        if (!covered.contains(c)) c,
      _on(weekday, first, last, start?.item.subjectId ?? subjectId),
    ]);
  }

  /// [next] is null to remove [old], and [old] null to add [next].
  WeekDraft replace(WeekClass? old, WeekClass? next) {
    final list = [...classes];
    if (old != null) list.remove(old);
    return _withClasses([...list, ?next]);
  }

  /// [c] with its length changed to [hours] periods, or null if a break, the
  /// end of the day or a limit is in the way.
  WeekClass? withHours(WeekClass c, int hours) {
    if (hours < 1 || hours > DayTimes.mostClasses) return null;
    final first = periods.indexWhere((p) => p.startMinute == c.startMinute);
    if (first >= 0) {
      final last = first + hours - 1;
      if (last < periods.length) {
        for (var row = first; row < last; row++) {
          if (hasBreakAfter(row)) return null;
        }
        return c.copyWith(endMinute: periods[last].endMinute, hours: hours);
      }
      return null;
    }
    final end = c.startMinute + hours * DayTimes.closestTo(periods).length;
    return end > 24 * 60 ? null : c.copyWith(endMinute: end, hours: hours);
  }

  /// A class other than [old] at the same time as [c], or null.
  WeekClass? clashOf(WeekClass c, {WeekClass? old}) {
    final others = [...classes]..remove(old);
    for (final other in others) {
      if (other.weekday == c.weekday &&
          other.overlaps(c.startMinute, c.endMinute)) {
        return other;
      }
    }
    return null;
  }

  /// Classes on the grid move along with their rows. All others, and those
  /// whose row is gone, stay at their time.
  WeekDraft withPeriods(List<Period> next) {
    final moved = {
      for (final p in placed)
        if (p.last < next.length)
          p.item: p.item.copyWith(
            startMinute: next[p.first].startMinute,
            endMinute: next[p.last].endMinute,
          ),
    };
    return WeekDraft(
      periods: next,
      classes: [for (final c in classes) moved[c] ?? c],
      newSubjects: newSubjects,
      showSaturday: showSaturday,
    );
  }

  WeekDraft withSaturday() => WeekDraft(
    periods: periods,
    classes: classes,
    newSubjects: newSubjects,
    showSaturday: true,
  );

  WeekDraft withSubject(Subject subject) => WeekDraft(
    periods: periods,
    classes: classes,
    newSubjects: [...newSubjects, subject],
    showSaturday: showSaturday,
  );

  WeekDraft withClasses(List<WeekClass> list) => _withClasses(list);

  /// Leaves out classes of subjects that are gone.
  WeekDraft onlySubjects(Set<int> saved) {
    final known = {...saved, for (final s in newSubjects) s.id};
    return classes.every((c) => known.contains(c.subjectId))
        ? this
        : _withClasses([
            for (final c in classes)
              if (known.contains(c.subjectId)) c,
          ]);
  }

  bool sameAs(WeekDraft other) {
    if (newSubjects.isNotEmpty || other.newSubjects.isNotEmpty) return false;
    if (!listEquals(periods, other.periods)) return false;
    final left = [...other.classes];
    return classes.length == left.length && classes.every(left.remove);
  }

  WeekClass _on(int weekday, int first, int last, int subjectId) => WeekClass(
    subjectId: subjectId,
    weekday: weekday,
    startMinute: periods[first].startMinute,
    endMinute: periods[last].endMinute,
    hours: last - first + 1,
  );

  WeekDraft _withClasses(List<WeekClass> list) => WeekDraft(
    periods: periods,
    classes: list,
    newSubjects: newSubjects,
    showSaturday: showSaturday,
  );

  String toJson() => jsonEncode({
    'v': 1,
    'saturday': showSaturday,
    'periods': [
      for (final p in periods) [p.startMinute, p.endMinute],
    ],
    'classes': [for (final c in classes) c.toNumbers()],
    'new': [
      for (final s in newSubjects) [s.id, s.name, s.code],
    ],
  });

  /// Null if [text] cannot be used, for example after an update.
  static WeekDraft? fromJson(String text) {
    try {
      final map = jsonDecode(text) as Map<String, Object?>;
      if (map['v'] != 1) return null;
      List<List<Object?>> rows(String key) =>
          (map[key]! as List).map((e) => e as List<Object?>).toList();
      return WeekDraft(
        showSaturday: map['saturday']! as bool,
        periods: [
          for (final p in rows('periods')) Period(p[0]! as int, p[1]! as int),
        ],
        classes: [
          for (final c in rows('classes')) WeekClass.fromNumbers(c.cast<int>()),
        ],
        newSubjects: [
          for (final s in rows('new'))
            Subject(
              id: s[0]! as int,
              name: s[1]! as String,
              code: s[2]! as String,
            ),
        ],
      );
    } on Object {
      return null;
    }
  }
}
