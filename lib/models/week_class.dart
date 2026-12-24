import 'package:flutter/foundation.dart';

import 'class_slot.dart';

/// A weekly class without an id. Two with the same content are the same.
@immutable
class WeekClass {
  const WeekClass({
    required this.subjectId,
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
    required this.hours,
  });

  WeekClass.of(ClassSlot slot)
    : subjectId = slot.subjectId,
      weekday = slot.weekday,
      startMinute = slot.startMinute,
      endMinute = slot.endMinute,
      hours = slot.hours;

  WeekClass.fromNumbers(List<int> n)
    : subjectId = n[0],
      weekday = n[1],
      startMinute = n[2],
      endMinute = n[3],
      hours = n[4];

  final int subjectId;
  final int weekday;
  final int startMinute;
  final int endMinute;
  final int hours;

  WeekClass copyWith({
    int? subjectId,
    int? startMinute,
    int? endMinute,
    int? hours,
  }) => WeekClass(
    subjectId: subjectId ?? this.subjectId,
    weekday: weekday,
    startMinute: startMinute ?? this.startMinute,
    endMinute: endMinute ?? this.endMinute,
    hours: hours ?? this.hours,
  );

  bool overlaps(int start, int end) => startMinute < end && start < endMinute;

  /// In the order of [WeekClass.fromNumbers].
  List<int> toNumbers() => [subjectId, weekday, startMinute, endMinute, hours];

  @override
  bool operator ==(Object other) =>
      other is WeekClass && listEquals(other.toNumbers(), toNumbers());

  @override
  int get hashCode => Object.hashAll(toNumbers());
}
