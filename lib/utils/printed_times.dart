/// Turns printed class times such as "8.50" or "1:15" into minutes. Pure
/// functions.
library;

import '../models/period.dart';
import 'day_periods.dart';

const shortestClass = 20;
const longestClass = 240;

const _day = 24 * 60;
const _noon = 12 * 60;

/// A period, and whether it is exactly what the photo says.
typedef ReadPeriod = ({Period period, bool isPrinted});

/// Minutes after midnight as printed, and whether it says am or pm.
({int minute, bool isExact})? readClock(String text) {
  final match = RegExp(
    r'^(\d{1,2})(?:\s*[:.]\s*(\d{2}))?\s*(?:hrs?)?\s*(?:([ap])\.?\s*m\.?)?$',
    caseSensitive: false,
  ).firstMatch(text.trim());
  if (match == null) return null;
  var hour = int.parse(match[1]!);
  final minute = int.parse(match[2] ?? '0');
  final half = match[3]?.toLowerCase();
  if (minute > 59 || hour > 23 || (half != null && (hour < 1 || hour > 12))) {
    return null;
  }
  if (half != null) hour = hour % 12 + (half == 'p' ? 12 : 0);
  return (minute: hour * 60 + minute, isExact: half != null || hour > 12);
}

/// Without am or pm, a time earlier than the one before it is in the
/// afternoon. Times that make no sense get a likely one instead.
List<ReadPeriod> readPeriods(List<(String, String)> printed) {
  final result = <ReadPeriod>[];
  var before = 0;

  /// Null if it cannot come after [from].
  int? after(int from, String text) {
    final clock = readClock(text);
    if (clock == null) return null;
    final (:minute, :isExact) = clock;
    if (minute >= from) return minute;
    final later = minute + _noon;
    final fits = later >= from && later - from <= longestClass && later < _day;
    return !isExact && fits ? later : null;
  }

  int? firstStart(String text) {
    final clock = readClock(text);
    if (clock == null) return null;
    final (:minute, :isExact) = clock;
    // The first class starts between 6:00 and 14:59.
    bool fits(int m) => 6 * 60 <= m && m < 15 * 60;
    if (fits(minute)) return minute;
    return !isExact && fits(minute + _noon) ? minute + _noon : null;
  }

  for (final (from, to) in printed.take(DayTimes.mostClasses)) {
    final start = result.isEmpty ? firstStart(from) : after(before, from);
    final end = start == null ? null : after(start + 1, to);
    if (start != null && end != null) {
      result.add((period: Period(start, end), isPrinted: true));
    } else {
      final length = _usualLength(result);
      final begin = start ?? (result.isEmpty ? 8 * 60 : before);
      if (begin + length > _day) break; // Its classes have no time left.
      result.add((period: Period(begin, begin + length), isPrinted: false));
    }
    before = result.last.period.endMinute;
  }
  return result;
}

int _usualLength(List<ReadPeriod> before) {
  final lengths = [
    for (final p in before)
      if (p.isPrinted) p.period.length,
  ]..sort();
  return lengths.isEmpty
      ? const DayTimes().length
      : lengths[lengths.length ~/ 2].clamp(shortestClass, longestClass);
}
