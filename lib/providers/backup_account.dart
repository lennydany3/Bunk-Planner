part of 'backup_provider.dart';

enum SignInResult {
  /// The window of Google was closed.
  cancelled,
  noInternet,
  failed,

  /// Signed in. The phone keeps what it has.
  done,

  /// The timetable came back from the cloud.
  restored,

  /// Signed in, but someone has to choose which timetable to keep.
  choosing,
}

enum DeleteResult { done, cancelled, noInternet, failed, onlyBackupDeleted }

/// Signing in and out, choosing, bringing back and deleting.
mixin _BackupAccount on ChangeNotifier, _BackupCopying {
  AccountService get _accounts;
  abstract BackupStatus _status;
  abstract BackupChoice? _choice;

  Future<void> check();
  Future<T> _next<T>(Future<T> Function() action);
  Future<bool> _reporting(Future<void> Function() action);
  void _report(Object error, StackTrace stack);
  void _stop();

  Future<SignInResult> signIn() async {
    try {
      final uid = await _accounts.signIn();
      if (uid == null) return SignInResult.cancelled;
    } on AccountOffline {
      return SignInResult.noInternet;
    } on TimeoutException {
      return SignInResult.noInternet;
    } catch (error, stack) {
      _report(error, stack);
      return SignInResult.failed;
    }
    final before = _state.replaced;
    final wasEmpty = _attendance.wholeCopy.isEmpty;
    await _remember(_state.copyWith(isSignedIn: true));
    await check();
    if (_choice != null) return SignInResult.choosing;
    final isRestored = _state.replaced != before || wasEmpty;
    return isRestored && !_attendance.wholeCopy.isEmpty
        ? SignInResult.restored
        : SignInResult.done;
  }

  /// Returns whether it worked. Without internet the question stays.
  Future<bool> choose({required bool keepPhone}) => _next(() async {
    final choice = _choice, uid = _accounts.uid;
    if (choice == null || uid == null) return false;
    _set(BackupStatus.working);
    final worked = await _reporting(() async {
      if (keepPhone) {
        await _upload(uid, choice.source?.revision);
      } else {
        await _load(uid, choice.source!, choice.cloud!);
      }
    });
    if (worked) {
      _choice = null;
      notifyListeners();
    } else if (_choice == null) {
      unawaited(check()); // The cloud changed meanwhile. Look again.
    } else if (_status == BackupStatus.waiting) {
      _set(BackupStatus.choosing);
    }
    return worked;
  });

  /// Tries one last backup. The timetable stays on the phone.
  Future<void> signOut() async {
    if (_choice == null) {
      await check().timeout(const Duration(seconds: 8), onTimeout: () {});
    }
    _stop();
    await _remember(_state.copyWith(isSignedIn: false));
    _set(BackupStatus.off);
    try {
      await _accounts.signOut();
    } catch (error, stack) {
      _report(error, stack);
    }
  }

  // The timetable that was replaced last.

  bool get canBringBack => _state.replaced != null;

  /// Swaps them, so this can be undone as well.
  Future<bool> bringBack() => _next(() async {
    final text = _state.replaced;
    if (text == null) return false;
    final owner = _state.replacedOwner;
    final worked = await _reporting(() async {
      await _replace(readBackupText(text));
      // Someone else's timetable must not end up in this account.
      if (owner != null && owner != _state.owner) {
        await _remember(_state.linked(owner: owner));
      }
    });
    if (worked) _set(_state.isSignedIn ? BackupStatus.waiting : _status);
    if (worked && _state.isSignedIn) unawaited(check());
    return worked;
  });

  // Deleting.

  /// Deletes the backup, then the account. The phone is up to the caller, and
  /// only after [DeleteResult.done].
  Future<DeleteResult> deleteAccount() => _next(() async {
    var isBackupGone = false;
    try {
      if (!await _accounts.confirm()) return DeleteResult.cancelled;
      final uid = _accounts.uid;
      if (uid == null) return DeleteResult.failed;
      _stop();
      await _cloud.delete(uid);
      isBackupGone = true;
      await _accounts.deleteAccount();
      return DeleteResult.done;
    } catch (error, stack) {
      final isOffline = error is AccountOffline || error is CloudOffline;
      if (!isOffline) _report(error, stack);
      if (isBackupGone) {
        // Otherwise the next check would put the backup back.
        await _remember(
          _state.linked(owner: _state.owner).copyWith(isSignedIn: false),
        );
        _set(BackupStatus.off);
        return DeleteResult.onlyBackupDeleted;
      }
      return isOffline ? DeleteResult.noInternet : DeleteResult.failed;
    }
  });

  /// Before the phone is emptied: signs out, so that an empty timetable never
  /// replaces the backup.
  Future<void> forget() async {
    _stop();
    final wasSignedIn = _state.isSignedIn;
    // Stops what is running at its next step, and waits for that.
    _state = _state.copyWith(isSignedIn: false);
    await _next(() async => _state = const SyncState());
    _set(BackupStatus.off);
    if (!wasSignedIn) return;
    try {
      await _accounts.signOut();
    } catch (error, stack) {
      _report(error, stack);
    }
  }
}
