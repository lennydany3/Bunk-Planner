import 'package:bunk_planner/config/sample_data.dart';
import 'package:bunk_planner/models/app_settings.dart';
import 'package:bunk_planner/models/attendance_book.dart';
import 'package:bunk_planner/models/backup_status.dart';
import 'package:bunk_planner/models/class_record.dart';
import 'package:bunk_planner/models/timetable_copy.dart';
import 'package:bunk_planner/models/timetable_setup.dart';
import 'package:bunk_planner/providers/attendance_provider.dart';
import 'package:bunk_planner/providers/backup_provider.dart';
import 'package:bunk_planner/services/account_service.dart';
import 'package:bunk_planner/utils/backup_format.dart';
import 'package:bunk_planner/utils/backup_words.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_cloud.dart';
import '../support/fakes.dart';

/// Starts on the Tuesday of the design, before the first class.
var now = DateTime(2026, 3, 24, 9);

class Phone {
  Phone(this.cloud, {TimetableSetup? setup}) : database = FlakyDatabase(setup) {
    addTearDown(close);
  }

  final FakeCloud cloud;
  final FlakyDatabase database;
  final settings = FakeSettings(const AppSettings(introDone: true));
  final accounts = FakeAccounts();
  final store = FakeStore();
  late AttendanceProvider attendance;
  late BackupProvider backup;
  bool isOpen = false;
  int timesReplaced = 0;

  Future<void> open() async {
    attendance = AttendanceProvider(
      database: database,
      settingsService: settings,
      clock: () => now,
    );
    await attendance.load();
    backup = BackupProvider(
      attendance: attendance,
      accounts: accounts,
      cloud: cloud,
      store: store,
      onReplaced: () => timesReplaced++,
      clock: () => now,
    );
    isOpen = true;
    await backup.start();
    await settle();
  }

  Future<void> settle() async {
    await backup.done;
    await attendance.saved;
  }

  Future<void> close() async {
    if (!isOpen) return;
    isOpen = false;
    await settle();
    backup.dispose();
    attendance.dispose();
  }

  Future<void> reopen() async {
    await close();
    await open();
  }

  /// Leaves the app, which is when changes go up.
  Future<void> hide() async {
    backup.appHidden();
    await settle();
  }

  void skipFirst() => attendance.skip(attendance.today.first);

  String get facts => copyFacts(attendance.wholeCopy);
  String get text => backupText(attendance.wholeCopy);
}

class FlakyDatabase extends FakeDatabase {
  FlakyDatabase(super.setup);

  bool refuses = false;

  @override
  Future<void> replaceAll(AttendanceBook book) async {
    if (refuses) throw StateError('disk full');
    await super.replaceAll(book);
  }
}

void main() {
  late FakeCloud cloud;
  late Phone phone;
  setUp(() async {
    now = DateTime(2026, 3, 24, 9);
    cloud = FakeCloud();
    phone = Phone(cloud, setup: sampleTimetable(now));
    await phone.open();
  });

  Future<Phone> emptyPhone() async {
    final other = Phone(cloud);
    await other.open();
    return other;
  }

  test('a guest never talks to Google', () async {
    phone.skipFirst();
    await phone.hide();
    phone.backup.appShown();
    await phone.reopen();
    expect(phone.accounts.timesStarted, 0);
    expect(cloud.documents, isEmpty);
    expect(phone.backup.status, BackupStatus.off);
  });

  group('signing in', () {
    test('a phone with a timetable is backed up', () async {
      expect(await phone.backup.signIn(), SignInResult.done);
      expect(backupText(cloud.copyOf('ann')!), phone.text);
      expect(phone.backup.status, BackupStatus.saved);
      expect(phone.backup.savedAt, now);
    });

    test('an empty phone gets it back, also what was marked', () async {
      phone.skipFirst();
      await phone.backup.signIn();
      final other = await emptyPhone();
      expect(await other.backup.signIn(), SignInResult.restored);
      expect(other.text, phone.text);
      expect(other.attendance.today.first.isSkipped, true);
      expect(other.backup.canBringBack, false); // There was nothing.
      await other.reopen();
      expect(other.text, phone.text);
      expect(cloud.writes, 1);
    });

    test('two different ones: nothing changes before the answer', () async {
      await phone.backup.signIn();
      final other = Phone(cloud, setup: sampleTimetable(now));
      await other.open();
      other.attendance.removeSubject(other.attendance.subjects.first);
      final mine = other.text, theirs = phone.text;
      expect(await other.backup.signIn(), SignInResult.choosing);
      expect(other.backup.status, BackupStatus.choosing);
      await other.hide();
      expect(other.text, mine);
      expect(backupText(cloud.copyOf('ann')!), theirs);

      expect(await other.backup.choose(keepPhone: false), true);
      expect(other.text, theirs);
      expect(other.timesReplaced, 1);
      expect(other.backup.choice, null);

      // Undo, and undo of the undo.
      expect(await other.backup.bringBack(), true);
      await other.settle();
      expect(other.text, mine);
      expect(backupText(cloud.copyOf('ann')!), mine);
      await other.backup.bringBack();
      expect(other.text, theirs);
    });

    test('keeping the phone replaces the backup', () async {
      await phone.backup.signIn();
      final other = Phone(cloud, setup: sampleTimetable(now));
      await other.open();
      other.skipFirst();
      await other.backup.signIn();
      cloud.isOffline = true;
      expect(await other.backup.choose(keepPhone: true), false);
      expect(other.backup.status, BackupStatus.choosing); // Still a question.
      cloud.isOffline = false;
      expect(await other.backup.choose(keepPhone: true), true);
      expect(backupText(cloud.copyOf('ann')!), other.text);
    });

    test('two equal ones need no question', () async {
      await phone.backup.signIn();
      final other = Phone(cloud, setup: sampleTimetable(now));
      await other.open();
      expect(await other.backup.signIn(), SignInResult.done);
      expect(other.backup.status, BackupStatus.saved);
      expect(cloud.writes, 1);
    });

    test('closing the window and no internet', () async {
      phone.accounts.next = null;
      expect(await phone.backup.signIn(), SignInResult.cancelled);
      phone.accounts.problem = const AccountOffline();
      expect(await phone.backup.signIn(), SignInResult.noInternet);
      expect(phone.backup.isSignedIn, false);
    });

    test('a cloud out of reach is not an empty one', () async {
      await phone.backup.signIn();
      final other = Phone(cloud, setup: sampleTimetable(now));
      await other.open();
      other.skipFirst();
      cloud.isOffline = true;
      expect(await other.backup.signIn(), SignInResult.done);
      expect(other.backup.status, BackupStatus.waiting);
      cloud.isOffline = false;
      other.backup.appShown();
      await other.settle();
      expect(other.backup.status, BackupStatus.choosing);
      expect(cloud.writes, 1);
    });
  });

  group('signed in', () {
    late Phone other;
    setUp(() async {
      await phone.backup.signIn();
      other = await emptyPhone();
      await other.backup.signIn();
      now = now.add(const Duration(minutes: 20));
    });

    test('a change goes up, and down to the other phone', () async {
      phone.skipFirst();
      await phone.hide();
      expect(cloud.writes, 2);
      expect(other.attendance.today.first.isSkipped, false);
      await other.reopen();
      expect(other.attendance.today.first.isSkipped, true);
      expect(other.backup.canBringBack, true);
      expect(cloud.writes, 2);
    });

    test('changes on both: asks when opening', () async {
      phone.skipFirst();
      await phone.hide();
      other.attendance.raiseMinimum();
      final mine = other.text;
      await other.reopen();
      expect(other.backup.choice!.cloud, isNotNull);
      expect(other.text, mine);
      expect(cloud.writes, 2);
    });

    test('at most every 10 minutes, a new timetable at once', () async {
      phone.skipFirst();
      await phone.hide();
      now = now.add(const Duration(minutes: 5));
      phone.attendance.raiseMinimum();
      await phone.hide();
      expect(cloud.writes, 2);
      now = now.add(const Duration(minutes: 6));
      await phone.hide();
      expect(cloud.writes, 3);
      now = now.add(const Duration(minutes: 1));
      final week = phone.attendance.savedWeek;
      phone.attendance.saveWeek(week.withClasses(week.classes.sublist(1)));
      await phone.settle();
      expect(cloud.writes, 4);
    });

    test('classes that count by themselves are not uploaded', () async {
      now = DateTime(2026, 3, 31, 18);
      await phone.reopen();
      await phone.hide();
      expect(phone.facts, isNot(copyFacts(cloud.copyOf('ann')!)));
      expect(cloud.writes, 1);
      // And no reason to ask when the other phone changed something.
      other.attendance.refresh();
      other.attendance.mark(other.attendance.today.first, ClassStatus.onDuty);
      await other.hide();
      expect(cloud.writes, 2);
      await phone.reopen();
      expect(phone.backup.choice, null);
      expect(phone.attendance.today.first.isOnDuty, true);
    });

    test('an upload whose answer got lost is no conflict', () async {
      phone.skipFirst();
      cloud.losesAnswer = true;
      await phone.hide();
      expect(phone.backup.status, BackupStatus.waiting);
      phone.attendance.raiseMinimum();
      await phone.reopen();
      expect(phone.backup.status, BackupStatus.saved);
      expect(phone.backup.choice, null);
      expect(backupText(cloud.copyOf('ann')!), phone.text);
    });

    test('saved by another phone in the middle of a check', () async {
      phone.skipFirst();
      cloud.duringRead = () async {
        other.attendance.raiseMinimum();
        await other.hide();
      };
      await phone.hide();
      expect(cloud.writes, 2); // Only the other phone.
      expect(phone.backup.status, BackupStatus.waiting);
      await phone.backup.check();
      expect(phone.backup.status, BackupStatus.choosing);
    });

    test('a damaged or newer backup is neither loaded nor replaced', () async {
      for (final (schema, status) in [
        (backupSchema + 1, BackupStatus.newerApp),
        (0, BackupStatus.damaged),
      ]) {
        final before = phone.text;
        cloud.documents['ann'] = CloudCopy(
          content: {'schema': schema},
          revision: 9,
        );
        await phone.reopen();
        expect(phone.backup.status, status);
        expect(phone.text, before);
        expect(cloud.documents['ann']!.revision, 9);
      }
    });

    test('if the phone cannot save it, everything stays', () async {
      phone.skipFirst();
      await phone.hide();
      final before = other.text;
      other.database.refuses = true;
      final errors = <Object>[];
      final report = FlutterError.onError;
      FlutterError.onError = (details) => errors.add(details.exception);
      await other.reopen();
      FlutterError.onError = report;
      expect(errors, hasLength(1));
      expect(other.backup.status, BackupStatus.failed);
      expect(other.text, before);
      other.database.refuses = false;
      await other.reopen();
      expect(other.text, phone.text);
    });

    test('logging out saves once more and keeps the phone', () async {
      phone.skipFirst();
      final before = phone.text;
      await phone.backup.signOut();
      expect(cloud.writes, 2);
      expect(phone.text, before);
      expect(phone.accounts.uid, null);
      phone.attendance.raiseMinimum();
      await phone.hide();
      expect(cloud.writes, 2);
      // The same account again: it goes on where it was.
      expect(await phone.backup.signIn(), SignInResult.done);
      expect(cloud.writes, 3);
    });

    test('another account gets nothing without a yes', () async {
      await phone.backup.signOut();
      phone.accounts.next = 'bob';
      expect(await phone.backup.signIn(), SignInResult.choosing);
      expect(phone.backup.choice!.cloud, null);
      await phone.hide();
      expect(cloud.documents.keys, ['ann']);
      await phone.backup.signOut();
      expect(cloud.documents.keys, ['ann']);
      await phone.backup.signIn();
      await phone.backup.choose(keepPhone: true);
      expect(cloud.documents.keys, ['ann', 'bob']);
    });

    test("bringing back someone else's timetable asks again", () async {
      final bobs = Phone(cloud, setup: sampleTimetable(now));
      await bobs.open();
      bobs.attendance.raiseMinimum();
      bobs.accounts.next = 'bob';
      await bobs.backup.signIn();
      await phone.backup.signOut();
      phone.accounts.next = 'bob';
      await phone.backup.signIn();
      await phone.backup.choose(keepPhone: false);
      expect(phone.text, bobs.text);
      final writes = cloud.writes;
      await phone.backup.bringBack(); // Ann's, while Bob is signed in.
      await phone.settle();
      expect(phone.backup.status, BackupStatus.choosing);
      expect(cloud.writes, writes);
    });
  });

  group('deleting', () {
    setUp(() => phone.backup.signIn());

    Future<void> emptyPhoneNow() async {
      await phone.backup.forget();
      phone.attendance.deleteEverything();
      await phone.settle();
    }

    test('this phone only: the backup stays', () async {
      final before = phone.text;
      // The worst moment: a check is just reading.
      phone.skipFirst();
      Future<void>? deleting;
      // Not waited for: deleting waits for the check itself.
      cloud.duringRead = () async {
        deleting = emptyPhoneNow();
      };
      await phone.backup.check();
      await deleting;
      await phone.hide();
      expect(phone.attendance.subjects, isEmpty);
      expect(backupText(cloud.copyOf('ann')!), before);
      expect(phone.backup.isSignedIn, false);
      expect(await phone.backup.signIn(), SignInResult.restored);
      expect(phone.text, before);
    });

    test('phone and account', () async {
      expect(await phone.backup.deleteAccount(), DeleteResult.done);
      await emptyPhoneNow();
      expect(cloud.documents, isEmpty);
      expect(phone.accounts.uid, null);
    });

    test('nothing is deleted without internet or without Google', () async {
      cloud.isOffline = true;
      expect(await phone.backup.deleteAccount(), DeleteResult.noInternet);
      cloud.isOffline = false;
      phone.accounts.isConfirmed = false;
      expect(await phone.backup.deleteAccount(), DeleteResult.cancelled);
      expect(cloud.documents, hasLength(1));
      expect(phone.backup.isSignedIn, true);
    });

    test('if only the backup could be deleted, it says so', () async {
      phone.accounts.deleteProblem = const AccountOffline();
      expect(
        await phone.backup.deleteAccount(),
        DeleteResult.onlyBackupDeleted,
      );
      await phone.hide();
      await phone.reopen();
      expect(cloud.documents, isEmpty); // Not put back.
      expect(phone.attendance.subjects, isNotEmpty);
    });
  });
}
