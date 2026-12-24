/// What the phone knows about its backup.
class SyncState {
  const SyncState({
    this.deviceId = '',
    this.isSignedIn = false,
    this.owner,
    this.revision,
    this.saved,
    this.savedAt,
    this.writeId = '',
    this.replaced,
    this.replacedOwner,
  });

  /// Made up once. Says nothing about the phone or the person.
  final String deviceId;
  final bool isSignedIn;

  /// The account that the timetable on this phone was backed up to. Stays
  /// after logging out, so it does not get into another account by accident.
  final String? owner;

  /// The last backup that phone and cloud both had, as text. Null before the
  /// first one.
  final int? revision;
  final String? saved;
  final DateTime? savedAt;

  /// Of the last upload that was tried. It may have arrived without the phone
  /// hearing about it.
  final String writeId;

  /// The timetable that was replaced last, and whose it was.
  final String? replaced;
  final String? replacedOwner;

  SyncState copyWith({String? deviceId, bool? isSignedIn, String? writeId}) =>
      SyncState(
        deviceId: deviceId ?? this.deviceId,
        isSignedIn: isSignedIn ?? this.isSignedIn,
        owner: owner,
        revision: revision,
        saved: saved,
        savedAt: savedAt,
        writeId: writeId ?? this.writeId,
        replaced: replaced,
        replacedOwner: replacedOwner,
      );

  /// Phone and cloud have the same now. Nulls: not backed up yet.
  SyncState linked({
    required String? owner,
    int? revision,
    String? saved,
    DateTime? savedAt,
  }) => SyncState(
    deviceId: deviceId,
    isSignedIn: isSignedIn,
    owner: owner,
    revision: revision,
    saved: saved,
    savedAt: savedAt,
    writeId: writeId,
    replaced: replaced,
    replacedOwner: replacedOwner,
  );

  SyncState keeping(String? replaced, {required String? of}) => SyncState(
    deviceId: deviceId,
    isSignedIn: isSignedIn,
    owner: owner,
    revision: revision,
    saved: saved,
    savedAt: savedAt,
    writeId: writeId,
    replaced: replaced,
    replacedOwner: of,
  );
}
