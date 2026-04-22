import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Kinds of in-app notifications a citizen can receive.
enum InboxNotificationType {
  reportReply,
  pickupUpdate,
  system;

  String get firestoreValue => switch (this) {
        InboxNotificationType.reportReply => 'report_reply',
        InboxNotificationType.pickupUpdate => 'pickup_update',
        InboxNotificationType.system => 'system',
      };

  static InboxNotificationType fromFirestore(String? value) {
    return InboxNotificationType.values.firstWhere(
      (t) => t.firestoreValue == value,
      orElse: () => InboxNotificationType.system,
    );
  }
}

@immutable
class InboxNotification {
  const InboxNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
    this.reportId,
    this.reportSnapshot,
    this.adminReply,
    this.adminEmail,
  });

  final String id;
  final InboxNotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  final String? reportId;

  /// Denormalized snapshot of the report (type, description, status,
  /// etc.) captured at the moment the notification was created. Stored
  /// so the detail card can render even if the original report is later
  /// deleted.
  final Map<String, dynamic>? reportSnapshot;

  final String? adminReply;
  final String? adminEmail;

  factory InboxNotification.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final createdTs = data['createdAt'];
    final readAt = data['readAt'];
    return InboxNotification(
      id: doc.id,
      type: InboxNotificationType.fromFirestore(data['type'] as String?),
      title: (data['title'] as String?) ?? 'Notification',
      body: (data['body'] as String?) ?? '',
      createdAt:
          createdTs is Timestamp ? createdTs.toDate() : DateTime.now(),
      read: readAt != null,
      reportId: data['reportId'] as String?,
      reportSnapshot:
          (data['reportSnapshot'] as Map?)?.cast<String, dynamic>(),
      adminReply: data['adminReply'] as String?,
      adminEmail: data['adminEmail'] as String?,
    );
  }
}

/// Read/write access to the signed-in user's in-app notifications
/// inbox, plus an admin helper for pushing a new notification into
/// another user's inbox (used for report replies). Rules allow admin
/// create + owner read/update/delete.
class InboxService extends ChangeNotifier {
  InboxService._();
  static final InboxService instance = InboxService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  int _unreadCount = 0;
  bool _loaded = false;

  int get unreadCount => _unreadCount;
  bool get hasLoadedOnce => _loaded;

  CollectionReference<Map<String, dynamic>> _inboxFor(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('notifications');

  /// Load the signed-in user's inbox (newest first) and update
  /// [unreadCount]. Safe to call multiple times; listeners are
  /// notified on each successful refresh.
  Future<List<InboxNotification>> fetchMine() async {
    final user = _auth.currentUser;
    if (user == null) {
      _unreadCount = 0;
      _loaded = true;
      notifyListeners();
      return const [];
    }

    final snap = await _inboxFor(user.uid)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();

    final items = snap.docs.map(InboxNotification.fromDoc).toList();
    _unreadCount = items.where((n) => !n.read).length;
    _loaded = true;
    notifyListeners();
    return items;
  }

  /// Refresh only the unread count (cheaper than fetching everything)
  /// - used by the home-screen bell badge.
  Future<void> refreshUnreadCount() async {
    final user = _auth.currentUser;
    if (user == null) {
      _unreadCount = 0;
      notifyListeners();
      return;
    }
    try {
      final snap = await _inboxFor(user.uid)
          .where('readAt', isNull: true)
          .limit(50)
          .get();
      _unreadCount = snap.docs.length;
      _loaded = true;
      notifyListeners();
    } catch (error) {
      debugPrint('InboxService: refreshUnreadCount failed: $error');
    }
  }

  /// Marks the given notification as read and decrements the local
  /// unread counter. Safe if already read.
  Future<void> markRead(InboxNotification notification) async {
    final user = _auth.currentUser;
    if (user == null || notification.read) return;
    await _inboxFor(user.uid).doc(notification.id).update({
      'readAt': FieldValue.serverTimestamp(),
    });
    _unreadCount = (_unreadCount - 1).clamp(0, 1 << 30);
    notifyListeners();
  }

  Future<void> deleteNotification(InboxNotification notification) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _inboxFor(user.uid).doc(notification.id).delete();
    if (!notification.read) {
      _unreadCount = (_unreadCount - 1).clamp(0, 1 << 30);
    }
    notifyListeners();
  }

  void reset() {
    _unreadCount = 0;
    _loaded = false;
    notifyListeners();
  }

  /// Admin-only: pushes a new notification into [targetUid]'s inbox.
  /// Firestore rules allow this only when the caller has the
  /// `admin: true` custom claim.
  Future<void> pushForAdmin({
    required String targetUid,
    required InboxNotificationType type,
    required String title,
    required String body,
    String? reportId,
    Map<String, dynamic>? reportSnapshot,
    String? adminReply,
    String? adminEmail,
  }) async {
    await _inboxFor(targetUid).add({
      'type': type.firestoreValue,
      'title': title,
      'body': body,
      'reportId': reportId,
      'reportSnapshot': reportSnapshot,
      'adminReply': adminReply,
      'adminEmail': adminEmail,
      'createdAt': FieldValue.serverTimestamp(),
      'readAt': null,
    });
  }
}
