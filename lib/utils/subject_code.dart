/// Short labels for the timetable grid, such as "CN" for Computer Networks.
library;

const longestCode = 5;

/// Words that do not get a letter: Formal Language and Automata is FLA.
const _smallWords = {'and', 'of', 'the', 'for', 'in', 'to', 'a', 'an', '&'};

/// A short word stays as it is, a longer one is cut to 4 letters, and several
/// words become their first letters.
String makeCode(String name) {
  final all = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final big = all.where((w) => !_smallWords.contains(w.toLowerCase())).toList();
  final words = big.isEmpty ? all.toList() : big;
  if (words.isEmpty) return '';
  if (words.length == 1) {
    final word = words.single;
    return word.runes.length <= longestCode ? word : _cut(word, 4);
  }
  return _cut(words.map((w) => _cut(w, 1).toUpperCase()).join(), longestCode);
}

/// [code], or with a number if one of [taken] is the same.
String uniqueCode(String code, Iterable<String> taken) {
  final used = {for (final c in taken) c.toLowerCase()};
  final start = code.isEmpty ? 'SUB' : code;
  var next = start;
  for (var n = 2; used.contains(next.toLowerCase()); n++) {
    next = '${_cut(start, longestCode - '$n'.length)}$n';
  }
  return next;
}

String _cut(String text, int length) =>
    String.fromCharCodes(text.runes.take(length));
