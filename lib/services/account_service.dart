import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Signing in needs internet.
class AccountOffline implements Exception {
  const AccountOffline();
}

/// Signing in with Google. Nothing here runs before someone asks for it, so
/// guests never talk to Google.
class AccountService {
  /// Deleting an account needs a sign-in that is at most this old.
  static const _fresh = Duration(minutes: 4);
  static const _patience = Duration(seconds: 20);

  Future<void>? _started;
  bool _googleReady = false;

  Future<void> start() async {
    final started = _started ??= Firebase.initializeApp();
    try {
      await started.timeout(_patience);
    } catch (_) {
      _started = null; // Tried again the next time.
      rethrow;
    }
  }

  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Null while signed out. Call [start] first.
  String? get uid => _auth.currentUser?.uid;

  /// Shows the window of Google. Returns the uid, or null if it was closed.
  Future<String?> signIn() async {
    await start();
    final credential = await _askGoogle();
    if (credential == null) return null;
    final result = await _reach(() => _auth.signInWithCredential(credential));
    return result.user?.uid;
  }

  Future<OAuthCredential?> _askGoogle() async {
    await _needInternet();
    if (!_googleReady) {
      // The ids come from google-services.json.
      await GoogleSignIn.instance.initialize();
      _googleReady = true;
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      if (error.code == GoogleSignInExceptionCode.interrupted) return null;
      rethrow;
    }
  }

  /// Google does not say when there is no internet.
  static Future<void> _needInternet() async {
    try {
      await InternetAddress.lookup('accounts.google.com')
          .timeout(const Duration(seconds: 6));
    } on SocketException {
      throw const AccountOffline();
    } on TimeoutException {
      throw const AccountOffline();
    }
  }

  /// Proves to the photo reader who is asking. Null while signed out.
  Future<String?> token({bool isNew = false}) async {
    await start();
    return _reach(() async => _auth.currentUser?.getIdToken(isNew));
  }

  Future<void> signOut() async {
    await start();
    await _auth.signOut();
    if (_googleReady) await GoogleSignIn.instance.signOut();
  }

  /// Before deleting: asks for the account again if that was too long ago.
  /// Returns false if the window was closed or another account was chosen.
  Future<bool> confirm() async {
    await start();
    final user = _auth.currentUser;
    if (user == null) return false;
    final last = user.metadata.lastSignInTime;
    if (last != null && DateTime.now().difference(last) < _fresh) return true;
    final credential = await _askGoogle();
    if (credential == null) return false;
    try {
      await _reach(() => user.reauthenticateWithCredential(credential));
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-mismatch') return false;
      rethrow;
    }
    return true;
  }

  Future<void> deleteAccount() async {
    await _reach(() async => _auth.currentUser?.delete());
    if (_googleReady) await GoogleSignIn.instance.signOut();
  }

  static Future<T> _reach<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(_patience);
    } on TimeoutException {
      throw const AccountOffline();
    } on FirebaseAuthException catch (error) {
      if (error.code == 'network-request-failed') throw const AccountOffline();
      rethrow;
    }
  }
}
