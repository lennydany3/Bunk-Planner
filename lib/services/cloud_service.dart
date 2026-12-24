import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/timetable_copy.dart';

/// Could not be reached, which never means that it is empty.
class CloudOffline implements Exception {
  const CloudOffline();
}

/// Another phone saved in the meantime.
class CloudConflict implements Exception {
  const CloudConflict();
}

/// The backup in Firestore: one document per person.
class CloudService {
  static const _patience = Duration(seconds: 20);

  FirebaseFirestore? _ready;

  /// Only after Firebase has started.
  FirebaseFirestore get _firestore => _ready ??= FirebaseFirestore.instance
    // SQLite already keeps everything on the phone.
    ..settings = const Settings(persistenceEnabled: false);

  DocumentReference<Map<String, dynamic>> _document(String uid) =>
      _firestore.doc('users/$uid/semesters/current');

  /// Null only if the cloud answered that there is none.
  Future<CloudCopy?> read(String uid) => _reach(() async {
    final found = await _document(uid)
        .get(const GetOptions(source: Source.server));
    return _copyOf(found.data());
  });

  static CloudCopy? _copyOf(Map<String, dynamic>? data) {
    if (data == null) return null;
    final revision = data['revision'], savedAt = data['updatedAt'];
    final writeId = data['writeId'];
    return CloudCopy(
      content: data,
      revision: revision is int ? revision : 0,
      savedAt: savedAt is Timestamp ? savedAt.toDate() : null,
      writeId: writeId is String ? writeId : '',
    );
  }

  /// Saves [content] on top of [revision], or as the first one if that is
  /// null. Returns the new revision.
  Future<int> write(
    String uid,
    Map<String, Object?> content, {
    required int? revision,
    required String deviceId,
    required String writeId,
  }) => _reach(
    () => _firestore.runTransaction((transaction) async {
      final document = _document(uid);
      final there = _copyOf((await transaction.get(document)).data());
      if (there?.revision != revision) throw const CloudConflict();
      final next = (revision ?? 0) + 1;
      transaction.set(document, {
        ...content,
        'revision': next,
        'updatedAt': FieldValue.serverTimestamp(),
        'deviceId': deviceId,
        'writeId': writeId,
      });
      return next;
    }, timeout: _patience),
  );

  Future<void> delete(String uid) => _reach(() => _document(uid).delete());

  static Future<T> _reach<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(_patience);
    } on TimeoutException {
      throw const CloudOffline();
    } on FirebaseException catch (error) {
      if (const {'unavailable', 'deadline-exceeded'}.contains(error.code)) {
        throw const CloudOffline();
      }
      rethrow;
    }
  }
}
