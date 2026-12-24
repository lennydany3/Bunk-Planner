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
  });

  final ClassSlot slot;
  final Subject subject;
  final String recordId;

  /// Null until it counts.
  final ClassStatus? status;

  bool get isSkipped => status == ClassStatus.skipped;
  bool get isCancelled => status == ClassStatus.cancelled;
  bool get isOnDuty => status == ClassStatus.onDuty;
}
