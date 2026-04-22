import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'admin_service.dart';
import '../data/mock_city_data.dart' as fallback;

/// Canonical list of weekday names in Monday-first order used across the app.
const List<String> kWeekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// A single municipal policy document for a city.
///
/// Holds the pickup schedule (weekday -> waste category) and the disposal
/// rules (waste category -> human readable instruction).
@immutable
class MunicipalPolicy {
  const MunicipalPolicy({
    required this.cityId,
    required this.displayName,
    required this.pickupSchedule,
    required this.rules,
    this.updatedAt,
  });

  final String cityId;
  final String displayName;
  final Map<String, String> pickupSchedule;
  final Map<String, String> rules;
  final DateTime? updatedAt;

  MunicipalPolicy copyWith({
    Map<String, String>? pickupSchedule,
    Map<String, String>? rules,
    DateTime? updatedAt,
  }) {
    return MunicipalPolicy(
      cityId: cityId,
      displayName: displayName,
      pickupSchedule: pickupSchedule ?? this.pickupSchedule,
      rules: rules ?? this.rules,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName,
      'pickupSchedule': pickupSchedule,
      'rules': rules,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory MunicipalPolicy.fromFirestore(
    String cityId,
    Map<String, dynamic> data,
  ) {
    final rawSchedule = data['pickupSchedule'];
    final rawRules = data['rules'];

    final schedule = <String, String>{};
    if (rawSchedule is Map) {
      rawSchedule.forEach((key, value) {
        if (key is String && value is String) schedule[key] = value;
      });
    }

    final rules = <String, String>{};
    if (rawRules is Map) {
      rawRules.forEach((key, value) {
        if (key is String && value is String) rules[key] = value;
      });
    }

    final updatedAt = data['updatedAt'];
    return MunicipalPolicy(
      cityId: cityId,
      displayName: (data['displayName'] as String?) ?? cityId,
      pickupSchedule: schedule,
      rules: rules,
      updatedAt: updatedAt is Timestamp ? updatedAt.toDate() : null,
    );
  }
}

/// Loads and caches municipal disposal policies from Firestore.
///
/// The app used to hardcode pickup schedules and disposal rules in
/// [fallback.municipalRulesByCity]. This service fetches the same data from
/// Firestore so it can be updated without shipping a new app build, and
/// falls back to the bundled constants when offline or when the document
/// hasn't been seeded yet.
class MunicipalService extends ChangeNotifier {
  MunicipalService._();

  static final MunicipalService instance = MunicipalService._();

  static const String _collection = 'municipal_policies';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  MunicipalPolicy? _policy;
  bool _initialized = false;

  /// Currently selected city. Defaults to the bundled [fallback.currentCity].
  String get currentCity => _policy?.cityId ?? fallback.currentCity;

  /// True once [init] has completed at least once (with either remote or
  /// fallback data).
  bool get isInitialized => _initialized;

  /// Active policy. Always non-null after [init] resolves.
  MunicipalPolicy get policy => _policy ?? _fallbackPolicy(fallback.currentCity);

  /// Weekday -> waste category map.
  Map<String, String> get weeklyPickupSchedule => policy.pickupSchedule;

  /// Waste category -> instruction map.
  Map<String, String> get rules => policy.rules;

  /// Loads the policy for [cityId] (defaults to current bundled city).
  ///
  /// Strategy:
  ///   1. Try Firestore with cache + server.
  ///   2. If the doc is missing, seed it with the bundled fallback data.
  ///   3. If anything fails (offline / permission denied), fall back to
  ///      the bundled constants so the rest of the app keeps working.
  Future<void> init({String? cityId}) async {
    final id = cityId ?? fallback.currentCity;
    try {
      final docRef = _firestore.collection(_collection).doc(id);
      final snapshot = await docRef.get();

      if (snapshot.exists) {
        final data = snapshot.data();
        if (data != null) {
          _policy = MunicipalPolicy.fromFirestore(id, data);
        } else {
          _policy = _fallbackPolicy(id);
        }
      } else {
        // First run against a fresh Firestore: seed the document so
        // authorities / ops can edit it in the console later.
        final seeded = _fallbackPolicy(id);
        final isAdmin = await AdminService.instance.isAdmin();
        if (isAdmin) {
          try {
            await docRef.set(seeded.toFirestore());
          } catch (seedError) {
            debugPrint('MunicipalService: seed failed for "$id": $seedError');
          }
        } else {
          // Non-admin users should not attempt policy writes because
          // Firestore rules intentionally block them.
          debugPrint(
            'MunicipalService: "$id" policy missing; using local fallback '
            'for non-admin user.',
          );
        }
        _policy = seeded;
      }
    } catch (error) {
      debugPrint('MunicipalService: remote fetch failed, using fallback: '
          '$error');
      _policy = _fallbackPolicy(id);
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  /// Forces a fresh fetch from Firestore. Safe to call any time after [init].
  Future<void> refresh() async {
    if (_policy == null) {
      await init();
      return;
    }
    await init(cityId: _policy!.cityId);
  }

  /// Writes [policy] back to `municipal_policies/{policy.cityId}`.
  /// Requires the caller to have the `admin: true` custom claim per
  /// Firestore rules. Updates the in-memory cache on success.
  Future<void> savePolicy(MunicipalPolicy policy) async {
    final docRef = _firestore.collection(_collection).doc(policy.cityId);
    await docRef.set(policy.toFirestore(), SetOptions(merge: true));
    _policy = policy.copyWith(updatedAt: DateTime.now());
    notifyListeners();
  }

  String instructionForCategory(String category, {String? fallbackText}) {
    return policy.rules[category] ??
        fallbackText ??
        'Follow local municipal guidance for this item.';
  }

  String pickupForDay(String day) {
    return policy.pickupSchedule[day] ?? 'No pickup';
  }

  String pickupForToday([DateTime? now]) {
    return pickupForDay(_todayName(now));
  }

  /// Returns the name of the next weekday (from [from]) on which [category]
  /// is scheduled for pickup, or 'Not scheduled' if none match.
  String nextPickupDayForCategory(String category, [DateTime? from]) {
    final current = from ?? DateTime.now();
    for (var i = 0; i < 7; i++) {
      final dayName = kWeekdayNames[(current.weekday - 1 + i) % 7];
      if (policy.pickupSchedule[dayName] == category) {
        return dayName;
      }
    }
    return 'Not scheduled';
  }

  String _todayName([DateTime? now]) {
    final current = now ?? DateTime.now();
    return kWeekdayNames[current.weekday - 1];
  }

  MunicipalPolicy _fallbackPolicy(String cityId) {
    final rulesForCity =
        fallback.municipalRulesByCity[cityId] ?? const <String, String>{};
    return MunicipalPolicy(
      cityId: cityId,
      displayName: cityId,
      pickupSchedule: Map<String, String>.from(fallback.weeklyPickupSchedule),
      rules: Map<String, String>.from(rulesForCity),
    );
  }
}
