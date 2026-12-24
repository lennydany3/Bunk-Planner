/// The subjects of a week that was read from a photo. Pure.
library;

import '../models/subject.dart';
import 'photo_week.dart';
import 'printed_subjects.dart';
import 'subject_code.dart';

/// Gives every printed subject an id: the one it already has in the app, or a
/// new one below zero.
class WeekSubjects {
  WeekSubjects({required this.existing, required this.hasList});

  final List<Subject> existing;

  /// Whether the photo has a subject list at all.
  final bool hasList;

  final added = <Subject>[];
  final codes = <int, String>{};

  /// Printed hours a week.
  final hours = <int, int>{};
  final unlisted = <int>{};
  final mayNotCountIds = <int>{};
  final _idByCode = <String, int>{};

  int idFor(PrintedSubject subject, String? option) {
    final key = option == null ? subject.code : '${subject.code} $option';
    return _idByCode[textKey(key)] ??= _addSubject(subject, option);
  }

  int _addSubject(PrintedSubject subject, String? option) {
    final name = option ?? subject.name;
    final id = _existingId(subject, name) ?? _newSubject(subject, name);
    if (subject.hours case final printed?) {
      hours[id] = (hours[id] ?? 0) + printed;
    }
    if (mayNotCount(subject.code) || mayNotCount(name)) {
      mayNotCountIds.add(id);
    } else if (!subject.isListed && hasList) {
      unlisted.add(id);
    }
    return id;
  }

  /// An elective goes by its name only: last semester's PE was another one.
  int? _existingId(PrintedSubject subject, String name) {
    Subject? by(String Function(Subject) read, String text) =>
        existing.where((s) => textKey(read(s)) == textKey(text)).firstOrNull;
    final same =
        (subject.isChoice ? null : by((s) => s.code, subject.code)) ??
        by((s) => s.name, name);
    if (same == null) return null;
    codes[same.id] = same.code;
    return same.id;
  }

  int _newSubject(PrintedSubject subject, String name) {
    for (final s in added) {
      if (textKey(s.name) == textKey(name)) return s.id;
    }
    final id = nextNewId(added);
    final printed = subject.isChoice
        ? subject.code.replaceFirst(RegExp(r'[-\s]*\d+$'), '')
        : subject.code;
    final code = uniqueCode(
      shortCode(printed, name),
      [...existing, ...added].map((s) => s.code),
    );
    codes[id] = code;
    added.add(Subject(id: id, name: name, code: code));
    return id;
  }
}
