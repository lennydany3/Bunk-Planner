/// The class times of a day. Pure functions.
library;

import 'dart:math' as math;

import '../models/period.dart';
import 'dates.dart';

const _dayEnd = 24 * 60;

/// Times that follow from five numbers.
class DayTimes {
  const DayTimes({
    this.first = 8 * 60,
    this.length = 50,
    this.count = 7,
    this.breakAfter = 3,
    this.breakMinutes = 20,
    this.lunchAfter = 5,
    this.lunchMinutes = 45,
  });

  static const step = 5;
  static const mostClasses = 12;

  final int first;
  final int length;
  final int count;

  /// The class before the break. 0 minutes means there is none.
  final int breakAfter;
  final int breakMinutes;
  final int lunchAfter;
  final int lunchMinutes;

  int get _end =>
      first +
      count * length +
      (breakAfter < count ? breakMinutes : 0) +
      (lunchAfter < count ? lunchMinutes : 0);

  List<Period> get periods {
    final result = <Period>[];
    var at = first;
    for (var i = 1; i <= count; i++) {
      result.add(Period(at, at + length));
      at += length;
      if (i == breakAfter) at += breakMinutes;
      if (i == lunchAfter) at += lunchMinutes;
    }
    return result;
  }

  /// The numbers that come closest to [periods].
  factory DayTimes.closestTo(List<Period> periods) {
    if (periods.isEmpty) return const DayTimes();
    final lengths = <int, int>{};
    for (final p in periods) {
      lengths[p.length] = (lengths[p.length] ?? 0) + 1;
    }
    final gaps = [
      for (var i = 1; i < periods.length; i++)
        if (periods[i].startMinute - periods[i - 1].endMinute case final gap
            when gap > 0)
          (after: i, minutes: gap),
    ];
    // The longest gap is lunch, and the longest one before it the break. A
    // single short gap is a break.
    ({int after, int minutes})? longest(
      Iterable<({int after, int minutes})> g,
    ) => g.fold(null, (a, b) => a == null || b.minutes > a.minutes ? b : a);
    var lunch = longest(gaps);
    var rest = longest(gaps.where((g) => g != lunch));
    if (rest == null && lunch != null && lunch.minutes < 30) {
      rest = lunch;
      lunch = null;
    }
    const usual = DayTimes();
    return DayTimes(
      first: periods.first.startMinute,
      length: lengths.entries
          .reduce((a, b) => b.value > a.value ? b : a)
          .key
          .clamp(20, 120),
      count: math.min(periods.length, mostClasses),
      breakAfter: rest?.after ?? usual.breakAfter,
      breakMinutes: math.min(rest?.minutes ?? 0, 60),
      lunchAfter: lunch?.after ?? usual.lunchAfter,
      lunchMinutes: math.min(lunch?.minutes ?? 0, 120),
    );
  }

  DayTimes _with({
    int? first,
    int? length,
    int? count,
    int? breakAfter,
    int? breakMinutes,
    int? lunchAfter,
    int? lunchMinutes,
  }) {
    final next = DayTimes(
      first: first ?? this.first,
      length: length ?? this.length,
      count: count ?? this.count,
      breakAfter: breakAfter ?? this.breakAfter,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      lunchAfter: lunchAfter ?? this.lunchAfter,
      lunchMinutes: lunchMinutes ?? this.lunchMinutes,
    );
    // No class may end after midnight.
    return next._end > _dayEnd ? this : next;
  }

  DayTimes moveFirst(int by) =>
      _with(first: (first + by).clamp(6 * 60, 18 * 60));
  DayTimes changeLength(int by) => _with(length: (length + by).clamp(20, 120));
  DayTimes changeCount(int by) =>
      _with(count: (count + by).clamp(1, mostClasses));
  DayTimes changeBreak(int by) =>
      _with(breakMinutes: (breakMinutes + by).clamp(0, 60));
  DayTimes changeLunch(int by) =>
      _with(lunchMinutes: (lunchMinutes + by).clamp(0, 120));

  /// 1, 2, 3 and so on, but never the place of the other one.
  DayTimes moveBreak() => _with(breakAfter: _nextPlace(breakAfter, lunchAfter));
  DayTimes moveLunch() => _with(lunchAfter: _nextPlace(lunchAfter, breakAfter));

  int _nextPlace(int from, int taken) {
    var next = from;
    for (var i = 0; i < count; i++) {
      next = next >= count - 1 ? 1 : next + 1;
      if (next != taken) return next;
    }
    return from;
  }
}

/// The day while it is being changed: the five numbers, and classes that were
/// changed one by one.
class DayPlan {
  DayPlan(this.periods) : times = DayTimes.closestTo(periods);

  DayPlan.from(this.times) : periods = times.periods;

  const DayPlan._(this.times, this.periods);

  static const shortest = 20;

  final DayTimes times;
  final List<Period> periods;

  /// Whether changing the five numbers would undo a single change.
  bool get hasSingleChanges {
    final plain = times.periods;
    if (plain.length != periods.length) return true;
    for (final (i, period) in periods.indexed) {
      if (period != plain[i]) return true;
    }
    return false;
  }

  DayPlan moveStart(int index, int by) => _change(index, by, 0);

  DayPlan moveEnd(int index, int by) => _change(index, 0, by);

  /// Other classes stay where they are, so there is not always room.
  DayPlan _change(int index, int startBy, int endBy) {
    final old = periods[index];
    final start = old.startMinute + startBy, end = old.endMinute + endBy;
    final from = index == 0 ? 0 : periods[index - 1].endMinute;
    final to = index == periods.length - 1
        ? _dayEnd
        : periods[index + 1].startMinute;
    final tooShort = end - start < shortest && end - start < old.length;
    if (start < from || end > to || tooShort) return this;
    return DayPlan._(times, [
      ...periods.take(index),
      Period(start, end),
      ...periods.skip(index + 1),
    ]);
  }
}

/// Periods for a timetable that was entered without them. Long classes count
/// as several periods. Classes that overlap more common ones are left out.
List<Period> periodsFromClasses(
  Iterable<({int startMinute, int endMinute, int hours})> classes,
) {
  final found = <Period, int>{};
  for (final c in classes) {
    final length = c.endMinute - c.startMinute;
    for (var i = 0; i < c.hours; i++) {
      final period = Period(
        c.startMinute + length * i ~/ c.hours,
        c.startMinute + length * (i + 1) ~/ c.hours,
      );
      found[period] = (found[period] ?? 0) + 1;
    }
  }
  final byUse = found.entries.toList()
    ..sort((a, b) {
      final use = b.value.compareTo(a.value);
      return use != 0 ? use : a.key.startMinute.compareTo(b.key.startMinute);
    });
  final result = <Period>[];
  for (final MapEntry(key: p) in byUse) {
    final overlaps = result.any(
      (r) => p.startMinute < r.endMinute && r.startMinute < p.endMinute,
    );
    if (!overlaps && result.length < DayTimes.mostClasses) result.add(p);
  }
  return result..sort((a, b) => a.startMinute.compareTo(b.startMinute));
}

/// For example `8:00 am`.
String clockTimeWithHalf(int minute) =>
    '${clockTime(minute)} ${minute % _dayEnd < 12 * 60 ? 'am' : 'pm'}';
