import 'class_record.dart';
import 'class_slot.dart';
import 'subject.dart';

/// One of today's classes.
class TodayClass {
  const TodayClass({
    required this.slot,
    required this.subject,
    required this.recordId,
    required this.status,
    required this.isOver,
    required this.isAnswered,
  });

  final ClassSlot slot;
  final Subject subject;
  final String recordId;

  /// Null until it counts.
  final ClassStatus? status;

  final bool isOver;

  /// Whether the user said so. If not, it was only filled in.
  final bool isAnswered;

  /// Over, and nobody said yet whether they went.
  bool get isAsking =>
      isOver &&
      (status == null || status == ClassStatus.attended && !isAnswered);

  /// Over, and the user said they went.
  bool get isWent => isOver && status == ClassStatus.attended && isAnswered;

  /// Still to come and not marked, so it can be skipped.
  bool get canBeSkipped =>
      !isOver && (status == null || status == ClassStatus.attended);

  bool get isSkipped => status == ClassStatus.skipped;
  bool get isCancelled => status == ClassStatus.cancelled;
  bool get isOnDuty => status == ClassStatus.onDuty;
}
