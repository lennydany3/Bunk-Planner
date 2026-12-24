part of 'backup_provider.dart';

/// Moving the timetable between phone and cloud, and remembering what both
/// have.
mixin _BackupCopying on ChangeNotifier {
  /// A Firestore document can have 1 MiB.
  static const _mostBytes = 900 * 1024;

  AttendanceProvider get _attendance;
  CloudService get _cloud;
  SyncStore get _store;
  VoidCallback? get _onReplaced;
  DateTime Function() get _clock;
  abstract SyncState _state;
  void _set(BackupStatus status);

  Future<void> _upload(String uid, int? revision) async {
    final copy = _attendance.wholeCopy;
    final content = packBackup(copy);
    final text = jsonEncode(content);
    final size = utf8.encode(text).length;
    if (kDebugMode) debugPrint('Backup: $size bytes');
    if (size > _mostBytes) return _set(BackupStatus.tooBig);
    final deviceId = _state.deviceId.isEmpty ? _madeUp() : _state.deviceId;
    // Kept before it is sent, in case the answer never comes. From here on
    // the timetable belongs to this account.
    final writeId = _madeUp();
    await _remember(
      (_state.owner == uid ? _state : _state.linked(owner: uid)).copyWith(
        deviceId: deviceId,
        writeId: writeId,
      ),
    );
    final next = await _cloud.write(
      uid,
      content,
      revision: revision,
      deviceId: deviceId,
      writeId: writeId,
    );
    await _link(uid, next, readBackupText(text), _clock());
    _set(BackupStatus.saved);
  }

  static String _madeUp() {
    final random = Random.secure();
    return [for (var i = 0; i < 16; i++) random.nextInt(16).toRadixString(16)]
        .join();
  }

  Future<void> _load(String uid, CloudCopy cloud, TimetableCopy content) async {
    await _replace(content);
    await _link(
      uid,
      cloud.revision,
      unpackBackup(cloud.content),
      cloud.savedAt,
    );
    _set(BackupStatus.saved);
  }

  /// Keeps what is on the phone now, so it can be brought back.
  Future<void> _replace(TimetableCopy content) async {
    final old = _attendance.wholeCopy;
    if (!old.isEmpty) {
      await _remember(_state.keeping(backupText(old), of: _state.owner));
    }
    await _attendance.replaceAll(content);
    _onReplaced?.call();
  }

  Future<void> _link(
    String uid,
    int revision,
    TimetableCopy content,
    DateTime? savedAt,
  ) => _remember(
    _state.linked(
      owner: uid,
      revision: revision,
      saved: backupText(content),
      savedAt: savedAt,
    ),
  );

  Future<void> _remember(SyncState state) async {
    _state = state;
    await _store.save(state);
  }
}
