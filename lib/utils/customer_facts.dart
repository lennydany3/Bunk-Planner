/// What the admin page says about customers. Pure functions.
library;

import '../models/class_record.dart';
import '../models/customer.dart';
import '../models/subject.dart';
import '../models/timetable_copy.dart';
import 'attendance_calculator.dart';
import 'backup_format.dart';
import 'class_schedule.dart';

typedef SubjectAnswer = ({Subject subject, AttendanceResult result});

/// Every subject, as it was when the backup was made.
List<SubjectAnswer> answersOf(TimetableCopy copy) => [
  for (final subject in copy.book.subjects)
    (subject: subject, result: _resultOf(copy, subject)),
];

AttendanceResult _resultOf(TimetableCopy copy, Subject subject) {
  final hours = hoursOf(copy.book, subject);
  return calculateAttendance(
    attended: hours.attended,
    held: hours.held,
    minimum: copy.settings.minimum,
    hoursPerClass: hours.hoursPerClass,
  );
}

/// All subjects together.
AttendanceResult overallOf(TimetableCopy copy) {
  var attended = 0, held = 0;
  for (final (subject: _, :result) in answersOf(copy)) {
    attended += result.attended;
    held += result.held;
  }
  return calculateAttendance(
    attended: attended,
    held: held,
    minimum: copy.settings.minimum,
  );
}

/// Whether any subject is below the minimum.
bool isBelowMinimum(Customer customer) => switch (customer.copy) {
  final copy? => answersOf(copy).any((a) => !a.result.isSafe),
  null => false,
};

/// The word next to a customer, such as "80.3%, low".
String customerStatus(Customer customer) => switch (customer.copy) {
  final copy? when isBelowMinimum(customer) =>
    '${overallOf(copy).percentLabel}, low',
  final copy? => overallOf(copy).percentLabel,
  null => switch (customer.fault) {
    BackupFault.newer => 'newer app',
    _ => 'damaged',
  },
};

/// Last backup first. One without a time comes last.
List<Customer> newestFirst(Iterable<Customer> customers) =>
    [...customers]..sort((a, b) {
      final x = a.savedAt, y = b.savedAt;
      if (x == null || y == null) {
        return x == y ? a.uid.compareTo(b.uid) : (x == null ? 1 : -1);
      }
      return y.compareTo(x);
    });

/// Looks in names, classes, ids and subjects.
List<Customer> search(List<Customer> customers, String words) {
  final wanted = words.trim().toLowerCase();
  if (wanted.isEmpty) return customers;
  return [
    for (final c in customers)
      if ([
        c.name,
        c.className,
        c.uid,
        for (final s in c.copy?.book.subjects ?? const <Subject>[]) s.name,
      ].any((text) => text.toLowerCase().contains(wanted)))
        c,
  ];
}

/// How many recorded classes have each status.
Map<ClassStatus, int> statusCounts(TimetableCopy copy) {
  final result = {for (final status in ClassStatus.values) status: 0};
  for (final record in copy.book.records.values) {
    result[record.status] = result[record.status]! + 1;
  }
  return result;
}

/// Every recorded class, newest first.
List<ClassRecord> historyOf(TimetableCopy copy) =>
    [...copy.book.records.values]..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      final byTime = (b.startMinute ?? 0).compareTo(a.startMinute ?? 0);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
