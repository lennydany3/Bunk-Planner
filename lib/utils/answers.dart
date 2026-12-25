import '../models/class_record.dart';
import '../models/today_class.dart';
import 'attendance_calculator.dart';
import 'dot_scene.dart';
import 'week_view.dart';

/// The words and picture that answer "can I skip?".
typedef Answer = ({String line1, String line2, DotClip clip, bool canSkip});

/// The answer for one class today. When [skipped], [result] already counts it.
Answer todayAnswer(
  String subject,
  AttendanceResult result, {
  required bool skipped,
}) {
  final skips = result.skipsLeft;
  if (skipped) {
    if (!result.isSafe) {
      return (
        line1: 'Skipped $subject,',
        line2: 'attend the next ${result.classesNeeded}.',
        clip: DotClip.classroom,
        canSkip: false,
      );
    }
    return (
      line1: 'Skipped $subject,',
      line2: _skipsLeft(skips),
      // The picture stays as it was before this skip.
      clip: skips + 1 > 1 ? DotClip.road : DotClip.door,
      canSkip: true,
    );
  }
  return switch (skips) {
    0 => (
      line1: 'Go to $subject today,',
      line2: 'attend ${result.classesNeeded} first.',
      clip: DotClip.classroom,
      canSkip: false,
    ),
    1 => (
      line1: 'Skip $subject once,',
      line2: "it's your last one.",
      clip: DotClip.door,
      canSkip: true,
    ),
    _ => (
      line1: 'Skip $subject today,',
      line2: _skipsLeft(skips),
      clip: DotClip.road,
      canSkip: true,
    ),
  };
}

/// The answer for a class that does not take place.
Answer cancelledAnswer(String subject) => (
  line1: '$subject is cancelled,',
  line2: "it doesn't count.",
  clip: DotClip.train,
  canSkip: true,
);

/// The answer for a class that is missed for college work.
Answer onDutyAnswer(String subject) => (
  line1: 'On duty for $subject,',
  line2: 'counts as present.',
  clip: DotClip.train,
  canSkip: true,
);

/// The question about a class that is over. [isCounted] is false if it ended
/// before it was added. The picture stays as it was before the class.
Answer askAnswer(
  String subject,
  AttendanceResult result, {
  required bool isCounted,
}) {
  final before = todayAnswer(subject, result, skipped: false);
  return (
    line1: 'Did you go to $subject?',
    line2: isCounted ? 'Counted as went.' : 'Not counted yet.',
    clip: before.clip,
    canSkip: before.canSkip,
  );
}

/// The answer for a class the user went to.
Answer wentAnswer(String subject, AttendanceResult result) {
  final before = todayAnswer(subject, result, skipped: false);
  return (
    line1: 'Went to $subject,',
    line2: "it's counted.",
    clip: before.clip,
    canSkip: before.canSkip,
  );
}

String _skipsLeft(int n) => n == 1 ? '1 skip left.' : '$n skips left.';

/// "79.6% now, 78.0% if you skip." or "79.6% now." Empty before the first
/// class that counts.
String attendanceLine(AttendanceResult now, AttendanceResult? afterSkip) {
  if (now.held == 0) return '';
  return afterSkip == null
      ? '${now.percentLabel} now.'
      : '${now.percentLabel} now, ${afterSkip.percentLabel} if you skip.';
}

/// The status in the class list on Today.
String todayClassStatus(TodayClass c, AttendanceResult result) {
  if (c.isWent) return 'went';
  if (c.isAsking) return c.status == null ? 'not counted' : 'went?';
  return todayStatus(result, c.status);
}

/// The status of a class that is still to come, or was marked.
String todayStatus(AttendanceResult result, ClassStatus? status) {
  if (status == ClassStatus.skipped) return 'skipped';
  if (status == ClassStatus.cancelled) return 'cancelled';
  if (status == ClassStatus.onDuty) return 'on duty';
  return switch (result.skipsLeft) {
    0 => 'attend',
    1 => 'last one',
    final n => '$n left',
  };
}

/// The second headline line above the week. [skips] is null without classes
/// that are still to come.
String weekHeadline(int? skips) => switch (skips) {
  null => 'nothing left to attend.',
  0 => 'go to all of it.',
  final n => 'skip up to $n.',
};

/// The word for one class of the week. Only coming ones need [result].
String weekStatus(WeekStatus status, AttendanceResult? result) =>
    switch (status) {
      WeekStatus.coming => todayStatus(result!, null),
      WeekStatus.over => 'over',
      WeekStatus.skipped => 'skipped',
      WeekStatus.cancelled => 'cancelled',
      WeekStatus.onDuty => 'on duty',
    };

/// The status in the subject list.
String subjectStatus(AttendanceResult result) => result.skipsLeft > 0
    ? '${result.skipsLeft} left'
    : 'attend ${result.classesNeeded}';

/// The answer for the picked days off. [days] are all short day names in
/// order and [picked] the indexes of the picked ones.
Answer daysOffAnswer(DaysOffResult result, List<String> days, Set<int> picked) {
  final names = joinDays(days, picked);
  return switch (result.outcome) {
    DaysOffOutcome.nothingPicked => (
      line1: 'Pick your days,',
      line2: "see if it's safe.",
      clip: DotClip.train,
      canSkip: true,
    ),
    DaysOffOutcome.safe => (
      line1: 'Take $names off,',
      line2: 'you stay safe.',
      clip: DotClip.train,
      canSkip: true,
    ),
    DaysOffOutcome.onlyJustSafe => (
      line1: 'Take $names off,',
      line2: 'only just safe.',
      clip: DotClip.door,
      canSkip: true,
    ),
    DaysOffOutcome.belowMinimum => (
      line1: 'Not $names,',
      line2:
          '${result.lowest!.name} hits ${result.lowest!.result.percentLabel}.',
      clip: DotClip.gate,
      canSkip: false,
    ),
  };
}

/// "Thu", "Thu and Fri", "Wed to Fri" or "Mon, Wed and Fri".
String joinDays(List<String> days, Set<int> picked) {
  final order = picked.toList()..sort();
  if (order.isEmpty) return '';
  final names = [for (final i in order) days[i]];
  if (order.length == 1) return names.single;
  final inARow = order.last - order.first == order.length - 1;
  if (order.length > 2 && inARow) return '${names.first} to ${names.last}';
  final start = names.sublist(0, names.length - 1).join(', ');
  return '$start and ${names.last}';
}

/// "Below 75%: CC, PE, DM", lowest first. Empty for a single subject, which
/// the headline already names.
String daysOffBelow(DaysOffResult result, int minimum) {
  final below = [
    for (final s in result.subjects)
      if (!s.result.isSafe) s.name,
  ];
  return below.length < 2 ? '' : 'Below $minimum%: ${below.join(', ')}';
}

/// "Uses 1 Maths, 1 DBMS", or empty.
String daysOffCost(DaysOffResult result) => result.subjects.isEmpty
    ? ''
    : 'Uses ${result.subjects.map((s) => '${s.classesMissed} ${s.name}').join(', ')}';
