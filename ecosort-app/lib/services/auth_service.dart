import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<UserCredential> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    _debugLogCredentials(action: 'LOGIN', email: cleanEmail, password: password);

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      if (kDebugMode) {
        debugPrint(
          '[Auth] LOGIN success uid=${credential.user?.uid} email=${credential.user?.email}',
        );
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        debugPrint('[Auth] LOGIN failure code="${e.code}" message="${e.message}"');
      }
      rethrow;
    }
  }

  Future<UserCredential> registerWithEmailPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final cleanEmail = email.trim();
    _debugLogCredentials(action: 'REGISTER', email: cleanEmail, password: password);

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      if (kDebugMode) {
        debugPrint(
          '[Auth] REGISTER success uid=${credential.user?.uid} email=${credential.user?.email}',
        );
      }

      final normalizedName = displayName?.trim();
      if (normalizedName != null && normalizedName.isNotEmpty) {
        await credential.user?.updateDisplayName(normalizedName);
        await credential.user?.reload();
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        debugPrint('[Auth] REGISTER failure code="${e.code}" message="${e.message}"');
      }
      rethrow;
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordResetEmail(String email) {
    final cleanEmail = email.trim();
    if (kDebugMode) {
      debugPrint('[Auth] RESET sending to "$cleanEmail"');
    }
    return _auth.sendPasswordResetEmail(email: cleanEmail);
  }

  /// Debug-only. Prints email + a safe password fingerprint so we can diagnose
  /// mismatches (whitespace, casing, length) without exposing the password.
  void _debugLogCredentials({
    required String action,
    required String email,
    required String password,
  }) {
    if (!kDebugMode) return;
    final trimmed = password.trim();
    final hasLeadingSpace = password.isNotEmpty && password.startsWith(' ');
    final hasTrailingSpace = password.isNotEmpty && password.endsWith(' ');
    final firstChar = password.isEmpty ? '' : password[0];
    final lastChar = password.isEmpty ? '' : password[password.length - 1];
    debugPrint(
      '[Auth] $action email="$email" '
      'pwLen=${password.length} '
      'pwTrimmedLen=${trimmed.length} '
      'leadingSpace=$hasLeadingSpace '
      'trailingSpace=$hasTrailingSpace '
      'firstCharCode=${firstChar.isEmpty ? "-" : firstChar.codeUnitAt(0)} '
      'lastCharCode=${lastChar.isEmpty ? "-" : lastChar.codeUnitAt(0)}',
    );
  }

  String friendlyError(Object error) {
    if (error is! FirebaseAuthException) {
      return 'Something went wrong. Please try again.';
    }

    switch (error.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'user-not-found':
        return 'No account found for this email. Create one instead.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect password. Tap "Forgot password?" to reset it.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Choose a stronger password with at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      default:
        return error.message ?? 'Authentication failed. Please try again.';
    }
  }
}
