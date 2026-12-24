import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../config/admin_config.dart';
import '../models/customer.dart';
import 'cloud_service.dart';

/// The rules in `firestore.rules` said no.
class NotAdmin implements Exception {
  const NotAdmin();
}

/// The browser did not open the window of Google.
class PopupBlocked implements Exception {
  const PopupBlocked();
}

/// Sign-in and reading for the admin page. Runs on the web only.
///
/// Who is the admin is decided by `firestore.rules`, not here: anything in the
/// page itself could be changed by whoever opens it.
class AdminService {
  static const _patience = Duration(seconds: 30);

  FirebaseAuth get _auth => FirebaseAuth.instance;

  String? get email => _auth.currentUser?.email;

  /// Returns whether someone is still signed in.
  Future<bool> start() async {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: AdminConfig.apiKey,
        appId: AdminConfig.appId,
        messagingSenderId: AdminConfig.senderId,
        projectId: AdminConfig.projectId,
        authDomain: AdminConfig.authDomain,
      ),
    ).timeout(_patience);
    final user = await _auth.authStateChanges().first.timeout(_patience);
    // Closing the tab signs out. This page shows other people's data.
    await _auth.setPersistence(Persistence.SESSION);
    return user != null;
  }

  /// False if the window of Google was closed.
  Future<bool> signIn() async {
    // Always asks which account, so a wrong one is easy to change.
    final google = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});
    try {
      await _auth.signInWithPopup(google);
      return true;
    } on FirebaseAuthException catch (error) {
      if (const {
        'popup-closed-by-user',
        'cancelled-popup-request',
      }.contains(error.code)) {
        return false;
      }
      if (error.code == 'popup-blocked') throw const PopupBlocked();
      rethrow;
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Everyone with a backup. One read per customer.
  Future<List<Customer>> customers() async {
    try {
      final found = await FirebaseFirestore.instance
          .collectionGroup('semesters')
          .get(const GetOptions(source: Source.server))
          .timeout(_patience);
      return [
        for (final document in found.docs)
          if (document.reference.parent.parent case final person?)
            Customer.read(person.id, CloudService.copyOf(document.data())!),
      ];
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') throw const NotAdmin();
      rethrow;
    }
  }
}
