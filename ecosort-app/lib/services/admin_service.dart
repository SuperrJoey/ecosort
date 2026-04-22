import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Resolves whether the currently signed-in user has the `admin: true`
/// custom claim granted via Firebase Admin SDK (see
/// `ecosort-backend/scripts/setAdmin.js`).
///
/// The result is cached per-uid so repeated `isAdmin()` calls during a
/// session don't re-hit Firebase. Call `clear()` on sign-out.
class AdminService extends ChangeNotifier {
  AdminService._();

  static final AdminService instance = AdminService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _cachedUid;
  bool _cachedResult = false;

  bool get cachedIsAdmin => _cachedResult;

  /// Returns true when the signed-in user has `admin: true` on their
  /// ID token. Pass [forceRefresh] to re-fetch the token from Firebase
  /// (needed right after the server-side claim is granted/revoked).
  Future<bool> isAdmin({bool forceRefresh = false}) async {
    final user = _auth.currentUser;
    if (user == null) {
      _update(null, false);
      return false;
    }

    if (!forceRefresh && _cachedUid == user.uid) {
      return _cachedResult;
    }

    try {
      final token = await user.getIdTokenResult(forceRefresh);
      final claim = token.claims?['admin'];
      final isAdminUser = claim == true;
      _update(user.uid, isAdminUser);
      return isAdminUser;
    } catch (error) {
      debugPrint('AdminService: isAdmin check failed: $error');
      _update(user.uid, false);
      return false;
    }
  }

  /// Clears the cached result. Call on sign-out so the next user
  /// doesn't inherit the previous decision.
  void clear() {
    if (_cachedUid == null && !_cachedResult) return;
    _cachedUid = null;
    _cachedResult = false;
    notifyListeners();
  }

  void _update(String? uid, bool value) {
    if (_cachedUid == uid && _cachedResult == value) return;
    _cachedUid = uid;
    _cachedResult = value;
    notifyListeners();
  }
}
