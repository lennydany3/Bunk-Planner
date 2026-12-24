import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/backup_status.dart';
import '../models/sync_state.dart';
import '../models/timetable_copy.dart';
import '../services/account_service.dart';
import '../services/cloud_service.dart';
import '../services/sync_store.dart';
import '../utils/backup_format.dart';
import '../utils/backup_plan.dart';
import 'attendance_provider.dart';

part 'backup_account.dart';
part 'backup_copying.dart';

/// Which timetable to keep. [cloud] is null if this account has none, but the
/// one on the phone is from another account.
typedef BackupChoice = ({TimetableCopy? cloud, CloudCopy? source});

/// Keeps a copy of the timetable in the cloud for people who signed in. The
/// phone stays in charge: no screen ever waits for this.
class BackupProvider extends ChangeNotifier
    with _BackupCopying, _BackupAccount {
  BackupProvider({
    required this._attendance,
    required this._accounts,
    required this._cloud,
    required this._store,
    this.isAvailable = true,
    this._onReplaced,
    this._clock = DateTime.now,
  });

  static const _wait = Duration(seconds: 60);
  static const _leastApart = Duration(minutes: 10);

  @override
  final AttendanceProvider _attendance;
  @override
  final AccountService _accounts;
  @override
  final CloudService _cloud;
  @override
  final SyncStore _store;
  @override
  final DateTime Function() _clock;

  /// What is half entered belongs to the old timetable.
  @override
  final VoidCallback? _onReplaced;

  /// While off, nobody can sign in.
  final bool isAvailable;

  @override
  SyncState _state = const SyncState();
  @override
  BackupStatus _status = BackupStatus.off;
  @override
  BackupChoice? _choice;
  Future<void> _work = Future.value();
  Timer? _timer;
  DateTime? _checkedAt;
  DateTime? _seenChange;
  int _seenTimetable = 0;
  bool _isDisposed = false;

  BackupStatus get status => _status;
  BackupChoice? get choice => _choice;
  bool get isSignedIn => _state.isSignedIn;
  DateTime? get savedAt => _state.savedAt;
  TimetableCopy get onPhone => _attendance.wholeCopy;

  /// Done once everything so far is finished.
  Future<void> get done => _work;

  /// Call after the attendance is loaded. Guests stay offline.
  Future<void> start() async {
    if (!isAvailable) return;
    _state = await _store.load();
    _seenChange = _attendance.changedAt;
    _seenTimetable = _attendance.timetableVersion;
    _attendance.addListener(_changed);
    if (!isSignedIn) return notifyListeners();
    _set(BackupStatus.waiting);
    unawaited(check());
  }

  void _changed() {
    if (!isSignedIn || _attendance.changedAt == _seenChange) return;
    _seenChange = _attendance.changedAt;
    if (_attendance.timetableVersion != _seenTimetable) {
      _seenTimetable = _attendance.timetableVersion;
      unawaited(check());
    } else {
      _timer ??= Timer(_wait, _checkIfDue);
    }
  }

  /// Uploads at most every 10 minutes.
  void _checkIfDue() {
    _timer?.cancel();
    _timer = null;
    if (!isSignedIn || !_hasChanged) return;
    final next = _state.savedAt?.add(_leastApart);
    final wait = next?.difference(_clock()) ?? Duration.zero;
    if (wait > Duration.zero && wait <= _leastApart) {
      _timer = Timer(wait, _checkIfDue);
    } else {
      unawaited(check());
    }
  }

  void appHidden() => _checkIfDue();

  /// Another phone may have saved in the meantime.
  void appShown() {
    if (!isSignedIn || _status == BackupStatus.working) return;
    final last = _checkedAt;
    if (last == null ||
        _status == BackupStatus.waiting ||
        _clock().difference(last).abs() > _leastApart) {
      unawaited(check());
    }
  }

  bool get _hasChanged => switch (_state.saved) {
    final saved? => _attendance.hasChangedSince(readBackupText(saved)),
    null => !_attendance.wholeCopy.isEmpty,
  };

  /// Compares phone and cloud and does what is needed. Also "Back up now".
  @override
  Future<void> check() => _next(_check);

  /// One thing after the other.
  @override
  Future<T> _next<T>(Future<T> Function() action) {
    final result = _work.then((_) => action());
    _work = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _check() async {
    if (!isSignedIn || _choice != null || _isDisposed) return;
    _set(BackupStatus.working);
    await _reporting(() async {
      await _accounts.start();
      final uid = _accounts.uid;
      if (uid == null) {
        // The account is gone, or was signed out somewhere else.
        await _remember(_state.copyWith(isSignedIn: false));
        return _set(BackupStatus.off);
      }
      final cloud = await _cloud.read(uid);
      _checkedAt = _clock();
      await _attendance.reload(); // With what notifications changed.
      // Logging out or deleting may have started meanwhile. An emptied phone
      // must never replace the backup.
      if (isSignedIn) await _compare(uid, cloud);
    });
  }

  Future<void> _compare(String uid, CloudCopy? cloud) async {
    // Checked before anything is replaced, on either side.
    final content = cloud == null ? null : unpackBackup(cloud.content);
    if (cloud != null &&
        cloud.revision != _state.revision &&
        cloud.writeId.isNotEmpty &&
        cloud.writeId == _state.writeId &&
        _state.owner == uid) {
      // An upload that arrived, but the answer got lost.
      await _link(uid, cloud.revision, content!, cloud.savedAt);
    }
    final isKnown = _state.owner == uid && _state.saved != null;
    final step = isKnown
        ? stepWhenOpening(
            phoneChanged: cloud == null || _hasChanged,
            cloudIsNewer: cloud != null && cloud.revision != _state.revision,
          )
        : stepWhenSigningIn(
            phoneHasOne: !_attendance.wholeCopy.isEmpty,
            cloudHasOne: content != null && !content.isEmpty,
            isOtherAccounts: _state.owner != null && _state.owner != uid,
          );
    switch (step) {
      case BackupStep.nothing:
        if (!isKnown && _state.owner != uid) {
          await _remember(_state.linked(owner: uid));
        }
        _set(BackupStatus.saved);
      case BackupStep.upload:
        await _upload(uid, cloud?.revision);
      case BackupStep.load:
        await _load(uid, cloud!, content!);
      case BackupStep.ask || BackupStep.askOtherAccount:
        if (content != null && _isSame(content)) {
          await _link(uid, cloud!.revision, content, cloud.savedAt);
          return _set(BackupStatus.saved);
        }
        _choice = (cloud: content, source: cloud);
        _set(BackupStatus.choosing);
    }
  }

  bool _isSame(TimetableCopy content) =>
      !_attendance.hasChangedSince(readBackupText(backupText(content)));

  /// Turns what goes wrong into a status. Nothing is lost: SQLite has it all.
  @override
  Future<bool> _reporting(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on CloudOffline {
      _set(BackupStatus.waiting);
    } on AccountOffline {
      _set(BackupStatus.waiting);
    } on TimeoutException {
      _set(BackupStatus.waiting);
    } on CloudConflict {
      // Someone else was faster. The next check sees their version.
      _choice = null;
      _set(BackupStatus.waiting);
      _timer ??= Timer(_wait, () {
        _timer = null;
        unawaited(check());
      });
    } on BackupException catch (error) {
      _set(switch (error.fault) {
        BackupFault.newer => BackupStatus.newerApp,
        BackupFault.damaged => BackupStatus.damaged,
      });
    } catch (error, stack) {
      _set(BackupStatus.failed);
      _report(error, stack);
    }
    return false;
  }

  @override
  void _report(Object error, StackTrace stack) => FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: stack, library: 'backup'),
  );

  @override
  void _set(BackupStatus status) {
    _status = status;
    if (!_isDisposed) notifyListeners();
  }

  @override
  void _stop() {
    _timer?.cancel();
    _timer = null;
    _choice = null;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _attendance.removeListener(_changed);
    super.dispose();
  }
}
