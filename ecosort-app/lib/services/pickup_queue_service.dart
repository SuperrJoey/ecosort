import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Units a user can choose when queuing waste for pickup. Kept short
/// and domain-relevant (kg is the default for aggregation).
enum PickupUnit {
  items,
  kg,
  bags;

  String get firestoreValue => switch (this) {
        PickupUnit.items => 'items',
        PickupUnit.kg => 'kg',
        PickupUnit.bags => 'bags',
      };

  String get displayLabel => switch (this) {
        PickupUnit.items => 'items',
        PickupUnit.kg => 'kg',
        PickupUnit.bags => 'bags',
      };

  static PickupUnit fromFirestore(String? value) {
    return PickupUnit.values.firstWhere(
      (u) => u.firestoreValue == value,
      orElse: () => PickupUnit.items,
    );
  }
}

/// Lifecycle of a pickup request from the moment the user adds it
/// until it is marked as collected by an admin.
enum PickupStatus {
  queued,
  scheduled,
  collected,
  cancelled;

  String get firestoreValue => switch (this) {
        PickupStatus.queued => 'queued',
        PickupStatus.scheduled => 'scheduled',
        PickupStatus.collected => 'collected',
        PickupStatus.cancelled => 'cancelled',
      };

  String get displayLabel => switch (this) {
        PickupStatus.queued => 'Queued',
        PickupStatus.scheduled => 'Scheduled',
        PickupStatus.collected => 'Collected',
        PickupStatus.cancelled => 'Cancelled',
      };

  static PickupStatus fromFirestore(String? value) {
    return PickupStatus.values.firstWhere(
      (s) => s.firestoreValue == value,
      orElse: () => PickupStatus.queued,
    );
  }
}

@immutable
class PickupItem {
  const PickupItem({
    required this.id,
    required this.uid,
    required this.userEmail,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.city,
    required this.status,
    required this.createdAt,
    required this.scheduledFor,
    this.note,
    this.instruction,
  });

  final String id;
  final String uid;
  final String? userEmail;
  final String category;
  final double quantity;
  final PickupUnit unit;
  final String city;
  final PickupStatus status;
  final DateTime createdAt;

  /// The next scheduled pickup date for this category at the time the
  /// user queued the item. Used by admins to group items by collection
  /// day.
  final DateTime? scheduledFor;
  final String? note;
  final String? instruction;

  String get quantityLabel {
    // Drop trailing zero decimals when the quantity is whole.
    final isWhole = quantity == quantity.roundToDouble();
    final qtyStr = isWhole
        ? quantity.toInt().toString()
        : quantity.toStringAsFixed(1);
    return '$qtyStr ${unit.displayLabel}';
  }

  factory PickupItem.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return PickupItem._fromMap(doc.id, data);
  }

  factory PickupItem.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    return PickupItem._fromMap(doc.id, data);
  }

  factory PickupItem._fromMap(String id, Map<String, dynamic> data) {
    final createdTs = data['createdAt'];
    final schedTs = data['scheduledFor'];
    return PickupItem(
      id: id,
      uid: (data['uid'] as String?) ?? '',
      userEmail: data['userEmail'] as String?,
      category: (data['category'] as String?) ?? 'Unknown',
      quantity: (data['quantity'] as num?)?.toDouble() ?? 0,
      unit: PickupUnit.fromFirestore(data['unit'] as String?),
      city: (data['city'] as String?) ?? '',
      status: PickupStatus.fromFirestore(data['status'] as String?),
      createdAt:
          createdTs is Timestamp ? createdTs.toDate() : DateTime.now(),
      scheduledFor: schedTs is Timestamp ? schedTs.toDate() : null,
      note: data['note'] as String?,
      instruction: data['instruction'] as String?,
    );
  }
}

/// Manages the per-user `users/{uid}/pickup_queue` subcollection used
/// for tracking which waste items each citizen wants collected at the
/// next matching pickup day. Admins aggregate this via a collection
/// group query for the "Today's collection" dashboard tile.
class PickupQueueService {
  PickupQueueService._();
  static final PickupQueueService instance = PickupQueueService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _userQueue {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('You must be signed in to modify the pickup queue.');
    }
    return _firestore.collection('users').doc(uid).collection('pickup_queue');
  }

  Future<PickupItem> addItem({
    required String category,
    required double quantity,
    required PickupUnit unit,
    required String city,
    DateTime? scheduledFor,
    String? note,
    String? instruction,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('You must be signed in to add pickup items.');
    }

    final payload = <String, dynamic>{
      'uid': user.uid,
      'userEmail': user.email,
      'category': category,
      'quantity': quantity,
      'unit': unit.firestoreValue,
      'city': city,
      'status': PickupStatus.queued.firestoreValue,
      'createdAt': FieldValue.serverTimestamp(),
      'scheduledFor':
          scheduledFor == null ? null : Timestamp.fromDate(scheduledFor),
      'note': note?.trim().isEmpty ?? true ? null : note!.trim(),
      'instruction': instruction,
    };

    final docRef = await _userQueue.add(payload);
    return PickupItem(
      id: docRef.id,
      uid: user.uid,
      userEmail: user.email,
      category: category,
      quantity: quantity,
      unit: unit,
      city: city,
      status: PickupStatus.queued,
      createdAt: DateTime.now(),
      scheduledFor: scheduledFor,
      note: payload['note'] as String?,
      instruction: instruction,
    );
  }

  /// Returns every item queued by the signed-in user, newest first.
  Future<List<PickupItem>> fetchMine() async {
    if (_auth.currentUser == null) return const [];
    final snap = await _userQueue
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map(PickupItem.fromDoc).toList();
  }

  Future<void> removeItem(String itemId) => _userQueue.doc(itemId).delete();

  /// Admin-only: aggregates every user's queue for the pickup day
  /// corresponding to `day` (matched by scheduledFor falling on the
  /// same calendar date) and (optionally) a specific category.
  Future<List<PickupItem>> fetchAllForDay({
    required DateTime day,
    String? category,
    Iterable<PickupStatus> statuses = const [
      PickupStatus.queued,
      PickupStatus.scheduled,
    ],
  }) async {
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    Query<Map<String, dynamic>> query = _firestore
        .collectionGroup('pickup_queue')
        .where('scheduledFor',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('scheduledFor', isLessThan: Timestamp.fromDate(dayEnd));

    if (category != null) {
      query = query.where('category', isEqualTo: category);
    }

    final snap = await query.get();
    final items = snap.docs.map(PickupItem.fromDoc).where((item) {
      return statuses.contains(item.status);
    }).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  /// Admin-only: marks an item as collected. Must address the item by
  /// its full path because `collection_group` queries return heterogeneous
  /// parents.
  Future<void> markCollected(PickupItem item) async {
    await _firestore
        .collection('users')
        .doc(item.uid)
        .collection('pickup_queue')
        .doc(item.id)
        .update({
      'status': PickupStatus.collected.firestoreValue,
      'collectedAt': FieldValue.serverTimestamp(),
    });
  }
}
