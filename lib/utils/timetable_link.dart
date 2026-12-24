/// Puts a whole timetable into a link and reads it back. Nothing is stored
/// online, and browsers do not send the part after the `#`. Pure functions.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../models/period.dart';
import '../models/shared_timetable.dart';

/// Old links have to keep working, so a new format gets a new number.
const _format = 1;

/// Capital letters and digits make a QR code smaller.
const _letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

/// In the second byte of a class: it is not exactly one period long.
const _ownTime = 0x80;

String timetableLink(SharedTimetable timetable, {required String site}) =>
    '$site/#${encodeTimetable(timetable)}';

String encodeTimetable(SharedTimetable timetable) {
  final out = BytesBuilder();
  void number(int value) {
    var rest = value;
    while (rest > 0x7F) {
      out.addByte(rest & 0x7F | 0x80);
      rest >>= 7;
    }
    out.addByte(rest);
  }

  void text(String value) {
    final bytes = utf8.encode(value);
    number(bytes.length);
    out.add(bytes);
  }

  void time(Period period) {
    number(period.startMinute);
    number(period.length);
  }

  out.addByte(_format);
  text(timetable.className);
  number(timetable.periods.length);
  timetable.periods.forEach(time);
  number(timetable.subjects.length);
  for (final (:code, :name) in timetable.subjects) {
    text(code);
    text(name);
  }
  number(timetable.classes.length);
  for (final c in timetable.classes) {
    number(c.subject);
    final row = timetable.periods.indexOf(c.time);
    final day = (c.weekday - 1) << 4;
    if (row >= 0 && row < 16) {
      out.addByte(day | row);
    } else {
      out.addByte(_ownTime | day);
      time(c.time);
    }
  }
  final bytes = out.toBytes();
  return _toLetters([...bytes, _checksum(bytes)]);
}

/// Null if the link is cut off, changed or from a newer app.
SharedTimetable? decodeTimetable(String data) {
  final all = _fromLetters(data);
  if (all == null || all.length < 2) return null;
  final bytes = Uint8List.sublistView(all, 0, all.length - 1);
  if (_checksum(bytes) != all.last || bytes.first != _format) return null;
  var at = 1;

  int number() {
    var value = 0;
    for (var shift = 0; shift < 21; shift += 7) {
      final byte = bytes[at++];
      value |= (byte & 0x7F) << shift;
      if (byte < 0x80) return value;
    }
    throw const FormatException();
  }

  String text() {
    final length = number();
    return utf8.decode(Uint8List.sublistView(bytes, at, at += length));
  }

  Period time() {
    final start = number(), length = number();
    if (length < 1 || start + length > 24 * 60) throw const FormatException();
    return Period(start, start + length);
  }

  List<T> each<T>(T Function() read) => [
    for (var i = number(); i > 0; i--) read(),
  ];

  try {
    final className = text();
    final periods = each(time);
    final subjects = each(() => (code: text(), name: text()));
    final classes = each(() {
      final subject = number(), place = bytes[at++];
      final weekday = (place >> 4 & 7) + 1;
      if (subject >= subjects.length || weekday > DateTime.sunday) {
        throw const FormatException();
      }
      return (
        subject: subject,
        weekday: weekday,
        time: place & _ownTime != 0 ? time() : periods[place & 15],
      );
    });
    if (at != bytes.length || classes.isEmpty) return null;
    return SharedTimetable(
      className: className,
      periods: periods,
      subjects: subjects,
      classes: classes,
    );
  } on FormatException {
    return null;
  } on RangeError {
    return null; // It says that there is more than there is.
  }
}

int _checksum(List<int> bytes) =>
    bytes.fold(7, (sum, byte) => (sum * 31 + byte) & 0xFF);

String _toLetters(List<int> bytes) {
  final out = StringBuffer();
  var waiting = 0, bits = 0;
  for (final byte in bytes) {
    waiting = (waiting << 8 | byte) & 0xFFF;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      out.write(_letters[waiting >> bits & 31]);
    }
  }
  if (bits > 0) out.write(_letters[waiting << (5 - bits) & 31]);
  return out.toString();
}

Uint8List? _fromLetters(String data) {
  final out = BytesBuilder();
  var waiting = 0, bits = 0;
  // Browsers may put a slash after the `#`.
  final letters = data.startsWith('/') ? data.substring(1) : data;
  for (final letter in letters.trim().toUpperCase().split('')) {
    final value = _letters.indexOf(letter);
    if (value < 0 || letter.isEmpty) return null;
    waiting = (waiting << 5 | value) & 0xFFF;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      out.addByte(waiting >> bits & 0xFF);
    }
  }
  return out.toBytes();
}
