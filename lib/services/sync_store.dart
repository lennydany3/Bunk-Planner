import 'package:shared_preferences/shared_preferences.dart';

import '../models/sync_state.dart';

/// Keeps the [SyncState]. "Delete data" clears it with the settings.
class SyncStore {
  static const _deviceId = 'sync.deviceId';
  static const _isSignedIn = 'sync.isSignedIn';
  static const _owner = 'sync.owner';
  static const _revision = 'sync.revision';
  static const _saved = 'sync.saved';
  static const _savedAt = 'sync.savedAt';
  static const _writeId = 'sync.writeId';
  static const _replaced = 'sync.replaced';
  static const _replacedOwner = 'sync.replacedOwner';

  Future<SyncState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedAt = prefs.getInt(_savedAt);
    return SyncState(
      deviceId: prefs.getString(_deviceId) ?? '',
      isSignedIn: prefs.getBool(_isSignedIn) ?? false,
      owner: prefs.getString(_owner),
      revision: prefs.getInt(_revision),
      saved: prefs.getString(_saved),
      savedAt: savedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(savedAt),
      writeId: prefs.getString(_writeId) ?? '',
      replaced: prefs.getString(_replaced),
      replacedOwner: prefs.getString(_replacedOwner),
    );
  }

  Future<void> save(SyncState state) async {
    final prefs = await SharedPreferences.getInstance();
    Future<void> text(String key, String? value) =>
        value == null ? prefs.remove(key) : prefs.setString(key, value);
    Future<void> number(String key, int? value) =>
        value == null ? prefs.remove(key) : prefs.setInt(key, value);
    // The old copy first: nothing may be lost if the app stops in between.
    await text(_replaced, state.replaced);
    await text(_replacedOwner, state.replacedOwner);
    await text(_deviceId, state.deviceId);
    await text(_owner, state.owner);
    await number(_revision, state.revision);
    await text(_saved, state.saved);
    await number(_savedAt, state.savedAt?.millisecondsSinceEpoch);
    await text(_writeId, state.writeId);
    await prefs.setBool(_isSignedIn, state.isSignedIn);
  }
}
