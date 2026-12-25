/// Calendar days are `DateTime.utc` at midnight, so adding a day always lands
/// on the next one, also when the clocks change.
library;

DateTime dateOf(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day);

DateTime addDays(DateTime date, int days) => date.add(Duration(days: days));

/// The moment [minute] minutes after midnight on [date], in local time.
DateTime momentOn(DateTime date, int minute) =>
    DateTime(date.year, date.month, date.day, minute ~/ 60, minute % 60);

/// For example `2026-03-24`. Sorts in calendar order.
String dateKey(DateTime date) => date.toIso8601String().substring(0, 10);

DateTime parseDateKey(String key) => DateTime.parse('${key}T00:00:00Z');

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// 1 is Monday.
String nameOfWeekday(int weekday) => _weekdays[weekday - 1];

String shortNameOfWeekday(int weekday) =>
    nameOfWeekday(weekday).substring(0, 3);

String weekdayName(DateTime date) => nameOfWeekday(date.weekday);

String shortWeekdayName(DateTime date) => weekdayName(date).substring(0, 3);

/// For example `30 Apr`.
String dayAndMonth(DateTime date) =>
    '${date.day} ${_months[date.month - 1].substring(0, 3)}';

/// For example `April 2027`.
String monthAndYear(DateTime date) => '${_months[date.month - 1]} ${date.year}';

/// The same day in another month, or its last day if that is earlier.
DateTime addMonths(DateTime date, int months) {
  final last = DateTime.utc(date.year, date.month + months + 1, 0);
  return date.day >= last.day
      ? last
      : DateTime.utc(date.year, date.month + months, date.day);
}

/// Minutes after midnight on a 12 hour clock, for example `1:00`.
String clockTime(int minute) {
  final hour = minute ~/ 60 % 12;
  return '${hour == 0 ? 12 : hour}:${'${minute % 60}'.padLeft(2, '0')}';
}
