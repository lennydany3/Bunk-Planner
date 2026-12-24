/// A subject with the hours entered when it was added.
class Subject {
  const Subject({
    required this.id,
    required this.name,
    this.startAttended = 0,
    this.startHeld = 0,
    this.hoursPerClass = 1,
  }) : assert(startAttended >= 0 && startAttended <= startHeld),
       assert(hoursPerClass > 0);

  final int id;
  final String name;

  // Starting numbers. Totals are these plus the class records, and are never
  // stored.
  final int startAttended;
  final int startHeld;

  /// 2 for a two hour lab.
  final int hoursPerClass;
}
