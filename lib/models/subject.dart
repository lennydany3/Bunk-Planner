/// A subject with the hours entered when it was added.
class Subject {
  const Subject({
    required this.id,
    required this.name,
    this.code = '',
    this.startAttended = 0,
    this.startHeld = 0,
    this.hoursPerClass = 1,
  }) : assert(startAttended >= 0 && startAttended <= startHeld),
       assert(hoursPerClass > 0);

  final int id;
  final String name;

  /// Short label for the grid, 1 to 5 letters.
  final String code;

  /// For headlines, where a long name would get very small.
  String get shortName =>
      name.length > _longestInHeadline && code.isNotEmpty ? code : name;

  static const _longestInHeadline = 12;

  // Starting numbers. Totals are these plus the class records, and are never
  // stored.
  final int startAttended;
  final int startHeld;

  /// The usual length while it has no weekly classes. With classes, their
  /// hours count.
  final int hoursPerClass;
}
