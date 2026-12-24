/// One teaching hour of the day. Periods only describe the grid: classes keep
/// their own times.
class Period {
  const Period(this.startMinute, this.endMinute)
    : assert(0 <= startMinute && startMinute < endMinute),
      assert(endMinute <= 24 * 60);

  /// Minutes after midnight.
  final int startMinute;
  final int endMinute;

  int get length => endMinute - startMinute;

  @override
  bool operator ==(Object other) =>
      other is Period &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute;

  @override
  int get hashCode => Object.hash(startMinute, endMinute);
}
