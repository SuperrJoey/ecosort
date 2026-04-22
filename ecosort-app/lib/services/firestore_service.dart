import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SavedScan {
  const SavedScan({
    required this.id,
    required this.category,
    required this.pointsEarned,
    required this.correctToday,
    required this.scannedAt,
    required this.confidence,
    required this.city,
    required this.instruction,
  });

  final String id;
  final String category;
  final int pointsEarned;
  final bool correctToday;
  final DateTime scannedAt;
  final double confidence;
  final String city;
  final String instruction;
}

class NextBadge {
  const NextBadge({
    required this.name,
    required this.currentPoints,
    required this.targetPoints,
  });

  final String name;
  final int currentPoints;
  final int targetPoints;

  int get pointsToGo => (targetPoints - currentPoints).clamp(0, targetPoints);
  double get progress {
    if (targetPoints <= 0) return 1;
    return (currentPoints / targetPoints).clamp(0, 1).toDouble();
  }
}

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.totalScans,
    required this.totalPoints,
    required this.correctDisposalsThisWeek,
    required this.streak,
    required this.recentScans,
    required this.co2SavedKg,
    required this.treesEquivalent,
    required this.nextBadge,
  });

  final int totalScans;
  final int totalPoints;
  final int correctDisposalsThisWeek;
  final int streak;
  final List<SavedScan> recentScans;
  final double co2SavedKg;
  final double treesEquivalent;
  final NextBadge nextBadge;
}

class ImpactSnapshot {
  const ImpactSnapshot({
    required this.totalScans,
    required this.totalPoints,
    required this.co2SavedKg,
    required this.treesEquivalent,
    required this.categoryCounts,
    required this.plasticKg,
    required this.paperKg,
    required this.organicKg,
    required this.eWasteKg,
    required this.hazardousKg,
    required this.nextBadge,
    required this.correctDisposalsThisWeek,
  });

  final int totalScans;
  final int totalPoints;
  final double co2SavedKg;
  final double treesEquivalent;
  final Map<String, int> categoryCounts;
  final double plasticKg;
  final double paperKg;
  final double organicKg;
  final double eWasteKg;
  final double hazardousKg;
  final NextBadge nextBadge;
  final int correctDisposalsThisWeek;
}

// Approximate CO2 saved (kg) per correctly sorted item in each category.
// Values are intentionally simple so "Total Impact" grows visibly with use.
const Map<String, double> _co2PerScan = {
  'Plastic Waste': 0.5,
  'Paper Waste': 0.3,
  'Organic Waste': 0.2,
  'E-Waste': 1.2,
  'Hazardous Waste': 0.8,
};
const double _defaultCo2PerScan = 0.3;

// Approximate kg of material per scan (for "my impact" breakdown).
const Map<String, double> _weightPerScan = {
  'Plastic Waste': 0.25,
  'Paper Waste': 0.5,
  'Organic Waste': 0.4,
  'E-Waste': 0.6,
  'Hazardous Waste': 0.2,
};
const double _defaultWeightPerScan = 0.3;

// ~21 kg CO2 absorbed per tree per year.
const double _co2PerTreePerYear = 21.0;

class _BadgeTier {
  const _BadgeTier(this.name, this.points);
  final String name;
  final int points;
}

const List<_BadgeTier> _badgeTiers = [
  _BadgeTier('Eco Sprout', 100),
  _BadgeTier('Eco Warrior', 500),
  _BadgeTier('Eco Expert', 1500),
  _BadgeTier('Eco Legend', 3000),
];

NextBadge _computeNextBadge(int points) {
  for (final tier in _badgeTiers) {
    if (points < tier.points) {
      return NextBadge(
        name: tier.name,
        currentPoints: points,
        targetPoints: tier.points,
      );
    }
  }
  // Past all tiers: show highest goal.
  return NextBadge(
    name: _badgeTiers.last.name,
    currentPoints: _badgeTiers.last.points,
    targetPoints: _badgeTiers.last.points,
  );
}

/// Aggregated view of pickup-relevant scan activity across every
/// user. Produced by [FirestoreService.fetchAdminOperationalSnapshot]
/// and rendered in the admin dashboard.
class AdminOperationalSnapshot {
  const AdminOperationalSnapshot({
    required this.totalScansToday,
    required this.totalScansThisWeek,
    required this.scansByCategoryToday,
    required this.scansByCategoryThisWeek,
    required this.totalEstimatedKgThisWeek,
    required this.totalCo2SavedKgThisWeek,
    required this.activeCitizensThisWeek,
    required this.generatedAt,
  });

  final int totalScansToday;
  final int totalScansThisWeek;

  /// Category -> number of scans logged today.
  final Map<String, int> scansByCategoryToday;

  /// Category -> number of scans logged since Monday of this week.
  final Map<String, int> scansByCategoryThisWeek;

  /// Rough estimate, using the same per-scan weights as the consumer
  /// impact screen, of how many kg of material was logged this week.
  final double totalEstimatedKgThisWeek;

  /// CO2 saved from correctly-disposed scans this week, in kg.
  final double totalCo2SavedKgThisWeek;

  /// Distinct uids that logged at least one scan this week.
  final int activeCitizensThisWeek;

  final DateTime generatedAt;

  int scansToday(String category) => scansByCategoryToday[category] ?? 0;
  int scansThisWeek(String category) => scansByCategoryThisWeek[category] ?? 0;
}

class FirestoreService {
  FirestoreService._();

  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get _user => _auth.currentUser;

  CollectionReference<Map<String, dynamic>> get _scansCollection {
    final uid = _user?.uid;
    if (uid == null) {
      throw StateError('User must be signed in to access scans.');
    }
    return _firestore.collection('users').doc(uid).collection('scans');
  }

  Future<void> saveScan({
    required String category,
    required int pointsEarned,
    required bool correctToday,
    required String city,
    required String instruction,
    required double confidence,
  }) async {
    if (_user == null) return;

    await _scansCollection.add({
      'category': category,
      'pointsEarned': pointsEarned,
      'correctToday': correctToday,
      'city': city,
      'instruction': instruction,
      'confidence': confidence,
      'scannedAt': Timestamp.now(),
      'uid': _user!.uid,
    });
  }

  Future<List<SavedScan>> fetchAllScans() async {
    if (_user == null) return const [];
    final snapshot =
        await _scansCollection.orderBy('scannedAt', descending: true).get();
    return snapshot.docs.map(_toSavedScan).toList();
  }

  Future<DashboardSnapshot> fetchDashboardSnapshot() async {
    if (_user == null) {
      return DashboardSnapshot(
        totalScans: 0,
        totalPoints: 0,
        correctDisposalsThisWeek: 0,
        streak: 0,
        recentScans: const [],
        co2SavedKg: 0,
        treesEquivalent: 0,
        nextBadge: _computeNextBadge(0),
      );
    }

    final allScans = await fetchAllScans();

    var totalPoints = 0;
    var co2Kg = 0.0;
    for (final scan in allScans) {
      totalPoints += scan.pointsEarned;
      if (scan.correctToday) {
        co2Kg += _co2PerScan[scan.category] ?? _defaultCo2PerScan;
      }
    }

    final now = DateTime.now();
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));

    var correctDisposalsThisWeek = 0;
    for (final scan in allScans) {
      if (scan.correctToday && !scan.scannedAt.isBefore(weekStart)) {
        correctDisposalsThisWeek += 1;
      }
    }

    var streak = 0;
    for (final scan in allScans) {
      if (scan.correctToday) {
        streak += 1;
      } else {
        break;
      }
    }

    return DashboardSnapshot(
      totalScans: allScans.length,
      totalPoints: totalPoints,
      correctDisposalsThisWeek: correctDisposalsThisWeek,
      streak: streak,
      recentScans: allScans.take(3).toList(),
      co2SavedKg: co2Kg,
      treesEquivalent: co2Kg / _co2PerTreePerYear,
      nextBadge: _computeNextBadge(totalPoints),
    );
  }

  Future<ImpactSnapshot> fetchImpactSnapshot() async {
    final allScans = _user == null ? <SavedScan>[] : await fetchAllScans();

    var totalPoints = 0;
    var co2Kg = 0.0;
    var plasticKg = 0.0;
    var paperKg = 0.0;
    var organicKg = 0.0;
    var eWasteKg = 0.0;
    var hazardousKg = 0.0;
    final counts = <String, int>{};

    for (final scan in allScans) {
      totalPoints += scan.pointsEarned;
      counts.update(scan.category, (v) => v + 1, ifAbsent: () => 1);
      if (scan.correctToday) {
        co2Kg += _co2PerScan[scan.category] ?? _defaultCo2PerScan;
      }
      final w = _weightPerScan[scan.category] ?? _defaultWeightPerScan;
      switch (scan.category) {
        case 'Plastic Waste':
          plasticKg += w;
          break;
        case 'Paper Waste':
          paperKg += w;
          break;
        case 'Organic Waste':
          organicKg += w;
          break;
        case 'E-Waste':
          eWasteKg += w;
          break;
        case 'Hazardous Waste':
          hazardousKg += w;
          break;
      }
    }

    final now = DateTime.now();
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    var correctThisWeek = 0;
    for (final scan in allScans) {
      if (scan.correctToday && !scan.scannedAt.isBefore(weekStart)) {
        correctThisWeek += 1;
      }
    }

    return ImpactSnapshot(
      totalScans: allScans.length,
      totalPoints: totalPoints,
      co2SavedKg: co2Kg,
      treesEquivalent: co2Kg / _co2PerTreePerYear,
      categoryCounts: counts,
      plasticKg: plasticKg,
      paperKg: paperKg,
      organicKg: organicKg,
      eWasteKg: eWasteKg,
      hazardousKg: hazardousKg,
      nextBadge: _computeNextBadge(totalPoints),
      correctDisposalsThisWeek: correctThisWeek,
    );
  }

  /// Admin-only: aggregates every user's scans from the start of the
  /// current week. Requires the caller to have the `admin: true`
  /// custom claim (enforced by Firestore rules' collection-group match
  /// on `/{path=**}/scans/{scanId}`).
  Future<AdminOperationalSnapshot> fetchAdminOperationalSnapshot() async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));

    final snap = await _firestore
        .collectionGroup('scans')
        .where('scannedAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(weekStart))
        .get();

    final byCategoryWeek = <String, int>{};
    final byCategoryToday = <String, int>{};
    final activeUids = <String>{};
    var totalToday = 0;
    var estimatedKg = 0.0;
    var co2Kg = 0.0;

    for (final doc in snap.docs) {
      final data = doc.data();
      final category = (data['category'] as String?) ?? 'Unknown';
      final uid = data['uid'] as String?;
      final ts = data['scannedAt'];
      final scannedAt =
          ts is Timestamp ? ts.toDate() : null;
      final correct = data['correctToday'] as bool? ?? false;

      byCategoryWeek.update(category, (v) => v + 1, ifAbsent: () => 1);
      if (uid != null && uid.isNotEmpty) activeUids.add(uid);

      estimatedKg += _weightPerScan[category] ?? _defaultWeightPerScan;
      if (correct) {
        co2Kg += _co2PerScan[category] ?? _defaultCo2PerScan;
      }

      if (scannedAt != null && !scannedAt.isBefore(todayStart)) {
        byCategoryToday.update(category, (v) => v + 1, ifAbsent: () => 1);
        totalToday += 1;
      }
    }

    return AdminOperationalSnapshot(
      totalScansToday: totalToday,
      totalScansThisWeek: snap.docs.length,
      scansByCategoryToday: byCategoryToday,
      scansByCategoryThisWeek: byCategoryWeek,
      totalEstimatedKgThisWeek: estimatedKg,
      totalCo2SavedKgThisWeek: co2Kg,
      activeCitizensThisWeek: activeUids.length,
      generatedAt: now,
    );
  }

  SavedScan _toSavedScan(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final timestamp = data['scannedAt'];
    final scannedAt =
        timestamp is Timestamp ? timestamp.toDate() : DateTime.now();
    return SavedScan(
      id: doc.id,
      category: data['category'] as String? ?? 'Unknown',
      pointsEarned: (data['pointsEarned'] as num?)?.toInt() ?? 0,
      correctToday: data['correctToday'] as bool? ?? false,
      scannedAt: scannedAt,
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0,
      city: data['city'] as String? ?? '',
      instruction: data['instruction'] as String? ?? '',
    );
  }
}
