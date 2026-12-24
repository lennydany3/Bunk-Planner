import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/subject.dart';
import 'package:bunk_planner/models/sync_state.dart';
import 'package:bunk_planner/models/timetable_copy.dart';
import 'package:bunk_planner/services/account_service.dart';
import 'package:bunk_planner/services/cloud_service.dart';
import 'package:bunk_planner/services/sync_store.dart';
import 'package:bunk_planner/utils/backup_format.dart';

class FakeStore implements SyncStore {
  FakeStore([this.state = const SyncState()]);

  SyncState state;

  @override
  Future<SyncState> load() async => state;

  @override
  Future<void> save(SyncState state) async => this.state = state;
}

class FakeAccounts implements AccountService {
  FakeAccounts({this.uid});

  @override
  String? uid;

  /// Who picks which account next. Null closes the window.
  String? next = 'ann';
  Object? problem;
  bool isConfirmed = true;
  Object? deleteProblem;
  int timesStarted = 0;

  @override
  Future<void> start() async => timesStarted++;

  /// The window of Google is open until this is done.
  Future<void>? window;

  @override
  Future<String?> signIn() async {
    await window;
    if (problem case final problem?) throw problem;
    return uid = next;
  }

  @override
  Future<String?> token({bool isNew = false}) async => switch (uid) {
    null => null,
    final uid => isNew ? '$uid-new' : uid,
  };

  @override
  Future<void> signOut() async => uid = null;

  @override
  Future<bool> confirm() async => isConfirmed;

  @override
  Future<void> deleteAccount() async {
    if (deleteProblem case final problem?) throw problem;
    uid = null;
  }
}

/// Firestore for several phones. Answers like the real one.
class FakeCloud implements CloudService {
  final documents = <String, CloudCopy>{};
  bool isOffline = false;

  /// The next upload arrives, but its answer does not.
  bool losesAnswer = false;
  int writes = 0;
  DateTime now = DateTime(2026, 3, 24, 9);

  /// Runs in the middle of the next read.
  Future<void> Function()? duringRead;

  TimetableCopy? copyOf(String uid) => switch (documents[uid]) {
    final copy? => unpackBackup(copy.content),
    null => null,
  };

  @override
  Future<CloudCopy?> read(String uid) async {
    if (isOffline) throw const CloudOffline();
    final result = documents[uid];
    final action = duringRead;
    duringRead = null;
    await action?.call();
    return result;
  }

  @override
  Future<int> write(
    String uid,
    Map<String, Object?> content, {
    required int? revision,
    required String deviceId,
    required String writeId,
  }) async {
    if (isOffline) throw const CloudOffline();
    if (documents[uid]?.revision != revision) throw const CloudConflict();
    writes++;
    final next = (revision ?? 0) + 1;
    documents[uid] = CloudCopy(
      content: content,
      revision: next,
      savedAt: now,
      writeId: writeId,
    );
    if (losesAnswer) {
      losesAnswer = false;
      throw const CloudOffline();
    }
    return next;
  }

  @override
  Future<void> delete(String uid) async {
    if (isOffline) throw const CloudOffline();
    documents.remove(uid);
  }
}

/// Ann backed up two subjects from another phone, the day before the design.
FakeCloud otherBackup() => FakeCloud()
  ..documents['ann'] = CloudCopy(
    content: packBackup(
      TimetableCopy(
        book: AttendanceBook(
          subjects: const [
            Subject(id: 1, name: 'Physics', startAttended: 30, startHeld: 36),
            Subject(id: 2, name: 'Law', startAttended: 20, startHeld: 24),
          ],
        ),
        settings: const AppSettings(introDone: true, personName: 'Ann'),
      ),
    ),
    revision: 3,
    savedAt: DateTime(2026, 3, 23, 9, 12),
  );
