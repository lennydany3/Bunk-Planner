/// The classes of one calendar week, and the scale they are drawn at. Pure
/// functions.
library;

import 'dart:math' as math;

import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/period.dart';
import '../models/subject.dart';
import 'attendance_calculator.dart';
import 'class_schedule.dart';
import 'dates.dart';
import 'day_periods.dart';

enum WeekStatus { coming, over, skipped, cancelled, onDuty }

/// One class on one day.
class WeekBlock {
  const WeekBlock({
    required this.recordId,
    required this.date,
    required this.subject,
    required this.startMinute,
    required this.endMinute,
    required this.hours,
    required this.status,
  });

  final String recordId;
  final DateTime date;
  final Subject subject;
  final int startMinute;
  final int endMinute;
  final int hours;
  final WeekStatus status;

  bool overlaps(int from, int to) => startMinute < to && from < endMinute;
}

/// Monday to Sunday of the week that has [day] in it.
List<DateTime> weekOf(DateTime day) => [
  for (var i = 1; i <= 7; i++) addDays(day, i - day.weekday),
];

/// All classes in the week of [now], in order.
///
/// What was recorded shows at the time it had then, also if the timetable
/// changed since.
List<WeekBlock> weekBlocks(
  AttendanceBook book, {
  required DateTime now,
  DateTime? semesterEnds,
}) {
  final blocks = <WeekBlock>[];
  for (final date in weekOf(dateOf(now))) {
    if (book.isHoliday(date)) continue;
    final day = <WeekBlock>[];
    final slots = slotsOn(book, date, semesterEnds: semesterEnds);
    for (final record in book.records.values) {
      if (record.date != date || record.slotId == null) continue;
      final slot = slots.where((s) => s.id == record.slotId).firstOrNull;
      final start = record.startMinute ?? slot?.startMinute;
      final end = record.endMinute ?? slot?.endMinute;
      if (start == null || end == null) continue;
      day.add(
        WeekBlock(
          recordId: record.id,
          date: date,
          subject: book.subject(record.subjectId),
          startMinute: start,
          endMinute: end,
          hours: record.hours,
          status: switch (record.status) {
            ClassStatus.attended => WeekStatus.over,
            ClassStatus.skipped => WeekStatus.skipped,
            ClassStatus.cancelled => WeekStatus.cancelled,
            ClassStatus.onDuty => WeekStatus.onDuty,
          },
        ),
      );
    }
    for (final slot in slots) {
      final id = slotRecordId(date, slot.id);
      if (book.records.containsKey(id)) continue;
      final isOver = !momentOn(date, slot.endMinute).isAfter(now);
      // A class that replaced a recorded one was not there yet.
      if (isOver &&
          day.any((b) => b.overlaps(slot.startMinute, slot.endMinute))) {
        continue;
      }
      day.add(
        WeekBlock(
          recordId: id,
          date: date,
          subject: book.subject(slot.subjectId),
          startMinute: slot.startMinute,
          endMinute: slot.endMinute,
          hours: slot.hours,
          status: isOver ? WeekStatus.over : WeekStatus.coming,
        ),
      );
    }
    blocks.addAll(day..sort((a, b) => a.startMinute.compareTo(b.startMinute)));
  }
  return blocks;
}

/// The most classes that can be skipped together with every subject staying
/// safe. [coming] has the hours of each class that is left, by subject.
int mostSkips(
  Iterable<(SubjectHours so, List<int> coming)> subjects, {
  required int minimum,
}) {
  var skips = 0;
  for (final (so, coming) in subjects) {
    final spare = 100 * so.attended - minimum * so.held;
    if (spare <= 0) continue;
    var hours = spare ~/ minimum;
    for (final length in [...coming]..sort()) {
      if (length > hours) break;
      hours -= length;
      skips++;
    }
  }
  return skips;
}

/// Where the minutes of a day are, from the first class to the end of the last.
class WeekScale {
  const WeekScale._(this.start, this.end, this.perMinute);

  static const _tallest = 440.0;
  static const _mostPerMinute = 1.02;

  /// Fits the day into [height], but leaves every class [smallest] pixels.
  factory WeekScale.fit({
    required List<WeekBlock> blocks,
    required List<Period> periods,
    required double height,
    required double smallest,
  }) {
    final times = blocks.isEmpty
        ? periods
        : [for (final b in blocks) Period(b.startMinute, b.endMinute)];
    if (times.isEmpty) return const WeekScale._(0, 0, 1);
    final start = times.map((t) => t.startMinute).reduce(math.min);
    final end = times.map((t) => t.endMinute).reduce(math.max);
    final shortest = times.map((t) => t.length).reduce(math.min);
    final fitting = math.min(
      _mostPerMinute,
      math.min(height, _tallest) / (end - start),
    );
    return WeekScale._(start, end, math.max(fitting, smallest / shortest));
  }

  final int start;
  final int end;
  final double perMinute;

  double get height => y(end);

  double y(num minute) => (minute - start) * perMinute;
}

/// The start times to write next to the grid. Leaves out those less than
/// [apart] pixels from the one before, or from [now].
List<int> startTimes(
  WeekScale scale, {
  required List<WeekBlock> blocks,
  required List<Period> periods,
  required double apart,
  int? now,
}) {
  final result = <int>[];
  final all = {
    for (final p in periods)
      if (p.startMinute >= scale.start && p.startMinute < scale.end)
        p.startMinute,
    for (final b in blocks) b.startMinute,
  }.toList()..sort();
  bool touches(int a, int b) => (scale.y(a) - scale.y(b)).abs() < apart;
  for (final minute in all) {
    if (now != null && touches(minute, now)) continue;
    if (result.isNotEmpty && touches(minute, result.last)) continue;
    result.add(minute);
  }
  return result;
}

/// When the period or class at each of [starts] ends, or null if that time has
/// no room below the start: it needs [line] pixels, like the start.
List<int?> endTimes(
  WeekScale scale, {
  required List<int> starts,
  required List<WeekBlock> blocks,
  required List<Period> periods,
  required double line,
}) {
  int? endOf(int start) {
    for (final p in periods) {
      if (p.startMinute == start) return p.endMinute;
    }
    final ends = {
      for (final b in blocks)
        if (b.startMinute == start) b.endMinute,
    };
    return ends.length == 1 ? ends.single : null;
  }

  return [
    for (final (i, start) in starts.indexed)
      scale.y(i + 1 < starts.length ? starts[i + 1] : scale.end) -
                  scale.y(start) <
              2 * line
          ? null
          : endOf(start),
  ];
}

/// Breaks of at least 15 minutes between [periods] that no class on
/// [firstDay], where the names go, runs into.
List<({String name, int from, int to})> namedGaps(
  WeekScale scale, {
  required List<Period> periods,
  required Iterable<WeekBlock> firstDay,
}) {
  final times = DayTimes.closestTo(periods);
  final result = <({String name, int from, int to})>[];
  for (var i = 1; i < periods.length; i++) {
    final from = periods[i - 1].endMinute, to = periods[i].startMinute;
    if (to - from < 15 || from < scale.start || to > scale.end) continue;
    if (firstDay.any((b) => b.overlaps(from, to))) continue;
    final isLunch = i == times.lunchAfter && times.lunchMinutes > 0;
    result.add((name: isLunch ? 'Lunch' : 'Break', from: from, to: to));
  }
  return result;
}
