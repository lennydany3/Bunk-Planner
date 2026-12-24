enum ClassStatus { attended, skipped, cancelled }

/// One class that counts, or that was cancelled.
class ClassRecord {
  const ClassRecord({
    required this.id,
    required this.subjectId,
    required this.date,
    required this.hours,
    required this.status,
    this.slotId,
  });

  final String id;
  final int subjectId;
  final DateTime date;
  final int hours;
  final ClassStatus status;

  /// The weekly class it belongs to. Null for one added by hand.
  final int? slotId;

  ClassRecord withStatus(ClassStatus status) => ClassRecord(
    id: id,
    subjectId: subjectId,
    date: date,
    hours: hours,
    status: status,
    slotId: slotId,
  );
}
