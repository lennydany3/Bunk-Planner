/// A cell of the table: [first] counts from 1, [count] is how many periods it
/// covers.
typedef ReadCell = ({int first, int count, String text});

/// What the reader copied from a photo, as printed. Nothing is checked yet.
class PhotoReading {
  const PhotoReading({
    this.className = '',
    required this.periods,
    required this.days,
    this.subjects = const [],
    this.choices = const [],
    this.unsure = const [],
    this.unusable = 0,
  });

  final String className;
  final List<(String, String)> periods;

  /// In the order of the photo. The name is null if it cannot be seen.
  final List<({String? name, List<ReadCell> cells})> days;
  final List<({String code, String name, String hours})> subjects;

  /// Codes that stand for one of several subjects.
  final List<({String code, List<String> options})> choices;

  /// The day is a name, or the number of the row.
  final List<({String day, int period, String reason})> unsure;

  /// Parts of the reply in another format. They are not dropped in silence.
  final int unusable;

  /// Keeps every part that can be used. Null if there is no table at all.
  static PhotoReading? fromJson(Object? json) {
    if (json is! Map || json['kind'] != 'timetable') return null;
    var unusable = 0;

    List<T> each<T>(Object? list, T Function(dynamic item) read) {
      final result = <T>[];
      if (list == null) return result;
      if (list is! List) {
        unusable++;
        return result;
      }
      for (final item in list) {
        try {
          result.add(read(item));
        } on Object {
          unusable++; // A missing field, or one of another type.
        }
      }
      return result;
    }

    final reading = (
      periods: each(json['periods'], (p) => (_text(p[0]), _text(p[1]))),
      days: each(
        json['days'],
        (d) => (
          name: d['day'] == null ? null : _text(d['day']),
          cells: each(
            d['cells'],
            (c) =>
                (first: _number(c[0]), count: _number(c[1]), text: _text(c[2])),
          ),
        ),
      ),
      subjects: each(
        json['subjects'],
        (s) => (
          code: _text(s['code'] ?? ''),
          name: _text(s['name'] ?? ''),
          hours: _text(s['hours'] ?? ''),
        ),
      ),
      choices: each(
        json['choices'],
        (c) => (code: _text(c['code']), options: each(c['options'], _text)),
      ),
      unsure: each(
        json['unsure'],
        (u) => (
          day: _text(u[0] ?? ''),
          period: _number(u[1]),
          reason: _text(u[2] ?? ''),
        ),
      ),
    );
    if (reading.periods.isEmpty || reading.days.every((d) => d.cells.isEmpty)) {
      return null;
    }
    final className = json['class_name'];
    return PhotoReading(
      className: className is String ? _text(className) : '',
      periods: reading.periods,
      days: reading.days,
      subjects: reading.subjects,
      choices: reading.choices,
      unsure: reading.unsure,
      unusable: unusable,
    );
  }

  static const _longestText = 80;

  static String _text(Object? value) {
    if (value is! String && value is! num) throw const FormatException();
    final text = '$value'.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.length > _longestText ? text.substring(0, _longestText) : text;
  }

  static int _number(Object? value) => switch (value) {
    final int number => number,
    final String text => int.parse(text.trim()),
    _ => throw const FormatException(),
  };
}
