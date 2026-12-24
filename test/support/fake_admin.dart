import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/customer.dart';
import 'package:bunk_planner/models/timetable_copy.dart';
import 'package:bunk_planner/services/admin_service.dart';
import 'package:bunk_planner/utils/backup_format.dart';
import 'package:bunk_planner/utils/class_schedule.dart';
import 'package:bunk_planner/utils/dates.dart';

import 'design_week.dart';

class FakeAdmin implements AdminService {
  FakeAdmin({this.isAdmin = true, this.people = const []});

  bool isAdmin;
  List<Customer> people;
  bool isSignedIn = false;
  bool closesWindow = false;
  Object? problem;

  @override
  String? get email => isSignedIn ? 'someone@example.com' : null;

  @override
  Future<bool> start() async => isSignedIn;

  @override
  Future<bool> signIn() async {
    if (problem case final problem?) throw problem;
    return isSignedIn = !closesWindow;
  }

  @override
  Future<void> signOut() async => isSignedIn = false;

  @override
  Future<List<Customer>> customers() async {
    if (problem case final problem?) throw problem;
    if (!isAdmin) throw const NotAdmin();
    return people;
  }
}

/// The week of the design with two classes recorded, read from a backup.
Customer arun(DateTime now) {
  final setup = designWeek(now);
  final tuesday = DateTime.utc(2026, 3, 24);
  final slots = setup.slots.where((s) => s.weekday == 2).toList();
  final records = [
    recordFor(slots[0], tuesday, ClassStatus.attended),
    recordFor(slots[1], tuesday, ClassStatus.skipped),
  ];
  return Customer.read(
    'uid-arun',
    CloudCopy(
      content: packBackup(
        TimetableCopy(
          book: AttendanceBook(
            subjects: setup.subjects,
            slots: setup.slots,
            periods: designPeriods,
            records: {for (final r in records) r.id: r},
          ),
          settings: AppSettings(
            personName: 'Arun K',
            className: 'CSE-A',
            semesterEnds: dateOf(DateTime(2026, 4, 30)),
          ),
        ),
      ),
      revision: 1,
      savedAt: DateTime(2026, 3, 24, 9, 12),
    ),
  );
}

Customer damaged() => Customer.read(
  'uid-broken',
  CloudCopy(
    content: const {'schema': backupSchema},
    revision: 1,
    savedAt: DateTime(2026, 3, 20),
  ),
);
