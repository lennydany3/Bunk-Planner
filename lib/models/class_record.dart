import 'class_slot.dart';

enum ClassStatus {
  attended,
  skipped,
  cancelled,

  /// Away for college work. Counts as present.
  onDuty;

  bool get isPresent => this == attended || this == onDuty;
}

/// One class that counts, or that was cancelled.
class ClassRecord {
  const ClassRecord({
    required this.id,
    required this.subjectId,
    required this.date,
    required this.hours,
    required this.status,
    this.slotId,
    this.startMinute,
    this.endMinute,
    this.isAnswered = false,
  });

  final String id;
  final int subjectId;
  final DateTime date;
  final int hours;
  final ClassStatus status;

  /// The weekly class it belongs to. Null for one added by hand.
  final int? slotId;

  /// When it was, also after the weekly class moved. Null if not known.
  final int? startMinute;
  final int? endMinute;

  /// Whether the user said so. If not, Bunk filled it in by itself.
  final bool isAnswered;

  /// The same record for a weekly class that took the place of the old one.
  ClassRecord on(ClassSlot slot, String id) => ClassRecord(
    id: id,
    subjectId: subjectId,
    date: date,
    hours: hours,
    status: status,
    slotId: slot.id,
    startMinute: startMinute,
    endMinute: endMinute,
    isAnswered: isAnswered,
  );

  ClassRecord withStatus(ClassStatus status) => ClassRecord(
    id: id,
    subjectId: subjectId,
    date: date,
    hours: hours,
    status: status,
    slotId: slotId,
    startMinute: startMinute,
    endMinute: endMinute,
    isAnswered: isAnswered,
  );
}
