import '../models/attendance_book.dart';
import '../models/class_record.dart';
import 'class_schedule.dart';
import 'dates.dart';
import 'dot_scene.dart';

/// Squares that fit in the picture: 16 rows of 20.
const semesterSquares = 320;

/// The semester as squares, and how many hours each square stands for.
({SemesterScene scene, int hoursPerSquare}) semesterGrid(
  AttendanceBook book, {
  required DateTime now,
  DateTime? semesterEnds,
}) {
  var attended = 0, held = 0;
  for (final subject in book.subjects) {
    attended += subject.startAttended;
    held += subject.startHeld;
  }

  // Starting hours have no dates, so their misses are spread out. After them
  // come the recorded classes in order.
  final records = book.records.values.where((r) => counts(book, r)).toList()
    ..sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : (a.slotId ?? 0).compareTo(b.slotId ?? 0);
    });
  final recorded = [
    for (final record in records)
      for (var i = 0; i < record.hours; i++)
        record.status == ClassStatus.attended,
  ];

  var total = held + recorded.length;
  if (semesterEnds != null) {
    for (
      var date = dateOf(now);
      !date.isAfter(semesterEnds);
      date = addDays(date, 1)
    ) {
      final hours = hoursToCome(
        book,
        date,
        now: now,
        semesterEnds: semesterEnds,
      );
      total += hours.values.expand((h) => h).fold(0, (a, b) => a + b);
    }
  }

  final size = (total + semesterSquares - 1) ~/ semesterSquares;
  if (size <= 1) {
    final scene = SemesterScene(
      attended: attended,
      held: held,
      total: total,
      recorded: recorded,
    );
    return (scene: scene, hoursPerSquare: 1);
  }
  final allHeld = held + recorded.length;
  final went = attended + recorded.where((went) => went).length;
  final heldSquares = allHeld ~/ size;
  final missedSquares = (2 * (allHeld - went) + size) ~/ (2 * size);
  final scene = SemesterScene(
    attended: (heldSquares - missedSquares).clamp(0, heldSquares),
    held: heldSquares,
    total: (total + size - 1) ~/ size,
  );
  return (scene: scene, hoursPerSquare: size);
}
