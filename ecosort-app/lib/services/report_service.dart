import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'inbox_service.dart';

/// Kinds of issues a citizen can report to municipal authorities.
enum IssueType {
  illegalDumping,
  missedPickup,
  overflowingBin,
  hazardousSpill,
  other;

  String get firestoreValue => switch (this) {
        IssueType.illegalDumping => 'illegal_dumping',
        IssueType.missedPickup => 'missed_pickup',
        IssueType.overflowingBin => 'overflowing_bin',
        IssueType.hazardousSpill => 'hazardous_spill',
        IssueType.other => 'other',
      };

  String get displayLabel => switch (this) {
        IssueType.illegalDumping => 'Illegal dumping',
        IssueType.missedPickup => 'Missed pickup',
        IssueType.overflowingBin => 'Overflowing bin',
        IssueType.hazardousSpill => 'Hazardous spill',
        IssueType.other => 'Other',
      };

  static IssueType fromFirestore(String? value) {
    return IssueType.values.firstWhere(
      (t) => t.firestoreValue == value,
      orElse: () => IssueType.other,
    );
  }
}

/// Lifecycle status of a report, updated by authorities (only the
/// `pending` default is set from the mobile app).
enum ReportStatus {
  pending,
  acknowledged,
  resolved;

  String get firestoreValue => switch (this) {
        ReportStatus.pending => 'pending',
        ReportStatus.acknowledged => 'acknowledged',
        ReportStatus.resolved => 'resolved',
      };

  String get displayLabel => switch (this) {
        ReportStatus.pending => 'Pending review',
        ReportStatus.acknowledged => 'Acknowledged',
        ReportStatus.resolved => 'Resolved',
      };

  static ReportStatus fromFirestore(String? value) {
    return ReportStatus.values.firstWhere(
      (s) => s.firestoreValue == value,
      orElse: () => ReportStatus.pending,
    );
  }
}

@immutable
class IssueReport {
  const IssueReport({
    required this.id,
    required this.uid,
    required this.userEmail,
    required this.city,
    required this.type,
    required this.description,
    required this.status,
    required this.reportedAt,
    this.category,
    this.locationNote,
    this.adminReply,
    this.adminReplyAt,
    this.adminEmail,
  });

  final String id;
  final String uid;
  final String? userEmail;
  final String city;
  final IssueType type;
  final String description;
  final ReportStatus status;
  final DateTime reportedAt;
  final String? category;
  final String? locationNote;

  /// Latest text reply from an admin, or null if the report has not
  /// been replied to yet.
  final String? adminReply;
  final DateTime? adminReplyAt;

  /// Email of the admin who composed [adminReply]. Kept for display
  /// only; the enforcement of admin identity lives in Firestore rules.
  final String? adminEmail;

  factory IssueReport.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final ts = data['reportedAt'];
    final replyTs = data['adminReplyAt'];
    return IssueReport(
      id: doc.id,
      uid: (data['uid'] as String?) ?? '',
      userEmail: data['userEmail'] as String?,
      city: (data['city'] as String?) ?? '',
      type: IssueType.fromFirestore(data['type'] as String?),
      description: (data['description'] as String?) ?? '',
      status: ReportStatus.fromFirestore(data['status'] as String?),
      reportedAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      category: data['category'] as String?,
      locationNote: data['locationNote'] as String?,
      adminReply: data['adminReply'] as String?,
      adminReplyAt: replyTs is Timestamp ? replyTs.toDate() : null,
      adminEmail: data['adminEmail'] as String?,
    );
  }

  /// A compact map used to denormalize the report into the
  /// notification payload so the citizen's inbox can render it even if
  /// the underlying doc disappears.
  Map<String, dynamic> toNotificationSnapshot() {
    return {
      'id': id,
      'type': type.firestoreValue,
      'typeLabel': type.displayLabel,
      'description': description,
      'category': category,
      'city': city,
      'status': status.firestoreValue,
      'locationNote': locationNote,
      'reportedAt': reportedAt.toIso8601String(),
    };
  }
}

/// Writes citizen reports to the `issue_reports` top-level collection and
/// reads back the signed-in user's own reports.
class ReportService {
  ReportService._();

  static final ReportService instance = ReportService._();

  static const String _collection = 'issue_reports';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection(_collection);

  Future<IssueReport> submitReport({
    required IssueType type,
    required String description,
    required String city,
    String? category,
    String? locationNote,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('You must be signed in to submit a report.');
    }

    final payload = <String, dynamic>{
      'uid': user.uid,
      'userEmail': user.email,
      'city': city,
      'type': type.firestoreValue,
      'description': description.trim(),
      'category': category,
      'locationNote': locationNote?.trim().isEmpty ?? true
          ? null
          : locationNote!.trim(),
      'status': ReportStatus.pending.firestoreValue,
      'reportedAt': FieldValue.serverTimestamp(),
    };

    final docRef = await _col.add(payload);
    return IssueReport(
      id: docRef.id,
      uid: user.uid,
      userEmail: user.email,
      city: city,
      type: type,
      description: description.trim(),
      status: ReportStatus.pending,
      reportedAt: DateTime.now(),
      category: category,
      locationNote: payload['locationNote'] as String?,
    );
  }

  /// Fetches reports authored by the signed-in user, newest first.
  Future<List<IssueReport>> fetchMyReports() async {
    final user = _auth.currentUser;
    if (user == null) return const [];

    final snap = await _col
        .where('uid', isEqualTo: user.uid)
        .orderBy('reportedAt', descending: true)
        .get();

    return snap.docs.map(IssueReport.fromDoc).toList();
  }

  /// Admin-only: fetches every report, optionally filtered by [status],
  /// newest first. Requires the caller to have the `admin: true`
  /// custom claim per Firestore rules.
  Future<List<IssueReport>> fetchAllReports({ReportStatus? status}) async {
    Query<Map<String, dynamic>> query = _col;
    if (status != null) {
      query = query.where('status', isEqualTo: status.firestoreValue);
    }
    final snap =
        await query.orderBy('reportedAt', descending: true).get();
    return snap.docs.map(IssueReport.fromDoc).toList();
  }

  /// Admin-only: moves a report to [status].
  Future<void> updateStatus(String reportId, ReportStatus status) async {
    await _col.doc(reportId).update({
      'status': status.firestoreValue,
      'statusUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Admin-only: saves [reply] onto the report and pushes a matching
  /// `report_reply` notification into the citizen's inbox. Also
  /// bumps the report status to "acknowledged" if it was still
  /// pending, so the inbox reflects real triage state.
  Future<void> replyToReport(
    IssueReport report, {
    required String reply,
  }) async {
    final trimmed = reply.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Reply cannot be empty.');
    }
    final admin = _auth.currentUser;
    if (admin == null) {
      throw StateError('You must be signed in to reply to reports.');
    }

    final nextStatus = report.status == ReportStatus.pending
        ? ReportStatus.acknowledged
        : report.status;

    await _col.doc(report.id).update({
      'adminReply': trimmed,
      'adminReplyAt': FieldValue.serverTimestamp(),
      'adminUid': admin.uid,
      'adminEmail': admin.email,
      'status': nextStatus.firestoreValue,
      'statusUpdatedAt': FieldValue.serverTimestamp(),
    });

    // Best-effort inbox push. Firestore rules allow admins to create
    // documents in any user's notifications subcollection.
    try {
      await InboxService.instance.pushForAdmin(
        targetUid: report.uid,
        type: InboxNotificationType.reportReply,
        title: 'Reply on your ${report.type.displayLabel} report',
        body: trimmed,
        reportId: report.id,
        reportSnapshot:
            report.copyWith(status: nextStatus).toNotificationSnapshot(),
        adminReply: trimmed,
        adminEmail: admin.email,
      );
    } catch (error) {
      debugPrint('ReportService: inbox push failed: $error');
    }
  }
}

extension IssueReportCopy on IssueReport {
  IssueReport copyWith({ReportStatus? status, String? adminReply}) {
    return IssueReport(
      id: id,
      uid: uid,
      userEmail: userEmail,
      city: city,
      type: type,
      description: description,
      status: status ?? this.status,
      reportedAt: reportedAt,
      category: category,
      locationNote: locationNote,
      adminReply: adminReply ?? this.adminReply,
      adminReplyAt: adminReplyAt,
      adminEmail: adminEmail,
    );
  }
}
