import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'notification_service.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const String _googleServerClientId =
      '622603662776-ndf333e6m11oemboj9e9jcrjgsktnq61.apps.googleusercontent.com';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _googleInitialized = false;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  String? get userEmail => _auth.currentUser?.email;
  String get displayName {
    final name = _auth.currentUser?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return 'PeakMomentum User';
  }

  Future<void> init() async {
    await _ensureGoogleInitialized();
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    try {
      await GoogleSignIn.instance.initialize(
        serverClientId: kIsWeb ? null : _googleServerClientId,
      );
      _googleInitialized = true;
    } catch (_) {
      // Non-fatal if platform does not support GoogleSignIn initialization
    }
  }

  Future<UserCredential> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final trimmedName = name.trim();
      if (trimmedName.isNotEmpty && cred.user != null) {
        await cred.user!.updateDisplayName(trimmedName);
        await cred.user!.reload();
      }
      if (cred.user != null) {
        await _ensureUserDoc(cred.user!, displayName: trimmedName);
      }
      notifyListeners();
      return cred;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    } catch (_) {
      throw const AuthException('Unable to create account. Please try again.');
    }
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (cred.user != null) {
        await _ensureUserDoc(cred.user!);
      }
      notifyListeners();
      return cred;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    } catch (_) {
      throw const AuthException('Unable to sign in. Please try again.');
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthException(
          'Google sign-in did not return an ID token. Please try again.',
        );
      }

      String? accessToken;
      try {
        final authz = await account.authorizationClient
            .authorizationForScopes(const ['email', 'profile']);
        accessToken = authz?.accessToken;
      } catch (_) {}

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );
      final cred = await _auth.signInWithCredential(credential);
      if (cred.user != null) {
        await _ensureUserDoc(cred.user!, displayName: account.displayName);
      }
      notifyListeners();
      return cred;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      throw AuthException(
        e.description?.isNotEmpty == true
            ? e.description!
            : 'Google sign-in failed. Please try again.',
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException('Google sign-in failed. Please try again.');
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    } catch (_) {
      throw const AuthException(
        'Could not send password reset email. Please try again.',
      );
    }
  }

  Future<void> signOut() async {
    await NotificationService.instance.deleteFcmTokenForSignOut();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('No signed-in account found.');
    }

    try {
      await _deleteUserFirestoreData(user.uid);
      await user.delete();
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    } catch (_) {
      throw const AuthException(
        'Could not delete account. Please sign out, sign back in, and try again.',
      );
    }
  }

  Future<void> _ensureUserDoc(User user, {String? displayName}) async {
    final docRef = _db.collection('users').doc(user.uid);
    final snap = await docRef.get();
    if (!snap.exists) {
      final resolvedName = (displayName != null && displayName.isNotEmpty)
          ? displayName
          : (user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : 'PeakMomentum User');
      await docRef.set({
        'uid': user.uid,
        'email': user.email ?? '',
        'displayName': resolvedName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _deleteUserFirestoreData(String uid) async {
    final userRef = _db.collection('users').doc(uid);
    for (final subcollection in const ['habits', 'history', 'devices']) {
      final snap = await userRef.collection(subcollection).get();
      if (snap.docs.isNotEmpty) {
        final batch = _db.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
    await userRef.delete();
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support for help.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email. Try signing in instead.';
      case 'weak-password':
        return 'Please choose a stronger password (at least 6 characters).';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled right now.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection and try again.';
      case 'requires-recent-login':
        return 'For security, please sign out and sign back in before deleting your account.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with the same email using a different sign-in method.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
