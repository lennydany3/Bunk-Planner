/// The subject list of a photo, and which subject a cell means. Pure.
library;

import '../models/photo_reading.dart';

/// For comparing printed text: "pe - 2" and "PE-2" are the same.
String textKey(String text) =>
    text.toUpperCase().replaceAll(RegExp(r'[\s.]+'), '');

const _noClass = {
  '', '-', '--', '---', 'BREAK', 'TEABREAK', 'SHORTBREAK', 'LUNCH', //
  'LUNCHBREAK', 'RECESS', 'INTERVAL', 'FREE', 'NIL',
};

bool isNoClass(String text) => _noClass.contains(textKey(text));

/// Library, sports, mentoring and similar.
bool mayNotCount(String text) => RegExp(
  r'^(lib|library|sports?|games?|pet|physical education|yoga|nss|ncc|clubs?|'
  r'mentor(ing)?|mentor hour|counsell?ing|self study|study hour)$',
  caseSensitive: false,
).hasMatch(text.trim());

final _labEnd = RegExp(r'[\s-]*\(?\blab(oratory)?\)?$', caseSensitive: false);

/// A subject as printed. A choice stands for one of several.
class PrintedSubject {
  const PrintedSubject({
    required this.code,
    required this.name,
    this.hours,
    this.options = const [],
    this.isListed = true,
  });

  final String code;
  final String name;
  final int? hours;
  final List<String> options;
  final bool isListed;

  bool get isChoice => options.length > 1;
}

/// "3+1" is 4. Null for anything that is not a plain sum.
int? readHours(String text) {
  final clean = text.replaceAll(RegExp(r'\s'), '');
  if (!RegExp(r'^\d{1,2}(\+\d{1,2})*$').hasMatch(clean)) return null;
  final sum = clean.split('+').fold(0, (sum, part) => sum + int.parse(part));
  return sum == 0 ? null : sum;
}

/// Codes with several options that are really in the table, in its order.
List<PrintedSubject> choicesOf(PhotoReading reading) {
  final list = PrintedSubjects(reading);
  final found = <String, PrintedSubject>{};
  for (final day in reading.days) {
    for (final cell in day.cells) {
      if (isNoClass(cell.text)) continue;
      final subject = list.find(cell.text).subject;
      if (subject.isChoice) found[subject.code] = subject;
    }
  }
  return found.values.toList();
}

/// [lab] is the text of a lab that has no line of its own in the list.
/// [isGuess] if the text was cut and only one code starts like it.
typedef FoundSubject = ({PrintedSubject subject, String? lab, bool isGuess});

class PrintedSubjects {
  PrintedSubjects(PhotoReading reading) {
    final grouped = <String, List<({String code, String name, int? hours})>>{};
    for (final s in reading.subjects) {
      final name = s.name.isEmpty ? s.code : s.name;
      if (name.isEmpty) continue;
      final code = s.code.isEmpty || s.code == '-' ? name : s.code;
      // A theory subject and its lab may share a code.
      final isLab = _labEnd.hasMatch(name) && !_labEnd.hasMatch(code);
      final own = isLab ? '$code LAB' : code;
      (grouped[textKey(own)] ??= []).add((
        code: own,
        name: name,
        hours: readHours(s.hours),
      ));
    }
    for (final MapEntry(:key, value: lines) in grouped.entries) {
      final names = {for (final l in lines) textKey(l.name): l.name};
      final hours = {for (final l in lines) l.hours};
      _byKey[key] = PrintedSubject(
        code: lines.first.code,
        name: lines.first.name,
        hours: hours.length == 1 ? hours.single : null,
        // The same code more than once is a choice as well.
        options: names.length > 1 ? names.values.toList() : const [],
      );
    }
    for (final c in reading.choices) {
      final options = {
        for (final o in c.options)
          if (o.isNotEmpty) textKey(o): o,
      }.values.toList();
      if (c.code.isEmpty || options.isEmpty) continue;
      final there = _byKey[textKey(c.code)];
      _byKey[textKey(c.code)] = PrintedSubject(
        code: c.code,
        name: options.length == 1 ? options.single : c.code,
        hours: there?.hours,
        options: options.length == 1 ? const [] : options,
      );
    }
  }

  final _byKey = <String, PrintedSubject>{};

  bool get isNotEmpty => _byKey.isNotEmpty;
  Iterable<PrintedSubject> get listed => _byKey.values;

  FoundSubject find(String text) {
    if (_exact(text) case final subject?) {
      return (subject: subject, lab: null, isGuess: false);
    }
    // "CN (Room 5)"
    final short = text.replaceAll(RegExp(r'\s*\([^)]*\)\s*$'), '');
    if (short.isNotEmpty) {
      if (_exact(short) case final subject?) {
        return (subject: subject, lab: null, isGuess: false);
      }
    }
    if (_labEnd.hasMatch(text)) {
      if (_exact(text.replaceFirst(_labEnd, '')) case final subject?) {
        return (subject: subject, lab: text, isGuess: false);
      }
    }
    final key = textKey(text);
    final similar = [
      for (final MapEntry(key: code, value: subject) in _byKey.entries)
        if (code.startsWith(key)) subject,
    ];
    if (similar.length == 1) {
      return (subject: similar.single, lab: null, isGuess: true);
    }
    return (
      subject: PrintedSubject(code: text, name: text, isListed: false),
      lab: null,
      isGuess: false,
    );
  }

  PrintedSubject? _exact(String text) {
    final key = textKey(text);
    if (key.isEmpty) return null;
    if (_byKey[key] case final subject?) return subject;
    for (final subject in _byKey.values) {
      if (textKey(subject.name) == key) return subject;
    }
    return null;
  }
}
