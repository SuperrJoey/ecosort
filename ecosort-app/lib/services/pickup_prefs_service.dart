import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'municipal_service.dart';
import 'notification_service.dart';

/// The five waste categories supported by the app. Kept here so the prefs
/// screen and countdown logic share the exact same list MunicipalService
/// publishes through [MunicipalPolicy.pickupSchedule].
const List<String> kPickupCategories = [
  'Plastic Waste',
  'Paper Waste',
  'Organic Waste',
  'E-Waste',
  'Hazardous Waste',
];

/// Per-user pickup preferences stored at
/// `users/{uid}/settings/pickupPrefs`.
@immutable
class PickupPrefs {
  const PickupPrefs({
    required this.enabledCategories,
    required this.reminderTime,
    required this.remindDayBefore,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.updatedAt,
  });

  /// Default prefs used when the user has not saved any yet.
  factory PickupPrefs.defaults() {
    return const PickupPrefs(
      enabledCategories: kPickupCategories,
      reminderTime: TimeOfDay(hour: 20, minute: 0),
      remindDayBefore: true,
    );
  }

  final List<String> enabledCategories;
  final TimeOfDay reminderTime;
  final bool remindDayBefore;
  final TimeOfDay? quietHoursStart;
  final TimeOfDay? quietHoursEnd;
  final DateTime? updatedAt;

  bool isEnabled(String category) => enabledCategories.contains(category);

  PickupPrefs copyWith({
    List<String>? enabledCategories,
    TimeOfDay? reminderTime,
    bool? remindDayBefore,
    Object? quietHoursStart = _sentinel,
    Object? quietHoursEnd = _sentinel,
    DateTime? updatedAt,
  }) {
    return PickupPrefs(
      enabledCategories: enabledCategories ?? this.enabledCategories,
      reminderTime: reminderTime ?? this.reminderTime,
      remindDayBefore: remindDayBefore ?? this.remindDayBefore,
      quietHoursStart: quietHoursStart == _sentinel
          ? this.quietHoursStart
          : quietHoursStart as TimeOfDay?,
      quietHoursEnd: quietHoursEnd == _sentinel
          ? this.quietHoursEnd
          : quietHoursEnd as TimeOfDay?,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'enabledCategories': enabledCategories,
      'reminderTime': _formatTime(reminderTime),
      'remindDayBefore': remindDayBefore,
      'quietHoursStart':
          quietHoursStart == null ? null : _formatTime(quietHoursStart!),
      'quietHoursEnd':
          quietHoursEnd == null ? null : _formatTime(quietHoursEnd!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory PickupPrefs.fromFirestore(Map<String, dynamic> data) {
    final rawCategories = data['enabledCategories'];
    final categories = <String>[];
    if (rawCategories is List) {
      for (final value in rawCategories) {
        if (value is String && kPickupCategories.contains(value)) {
          categories.add(value);
        }
      }
    }

    final ts = data['updatedAt'];
    return PickupPrefs(
      enabledCategories:
          categories.isEmpty ? kPickupCategories : categories,
      reminderTime:
          _parseTime(data['reminderTime']) ?? const TimeOfDay(hour: 20, minute: 0),
      remindDayBefore: data['remindDayBefore'] is bool
          ? data['remindDayBefore'] as bool
          : true,
      quietHoursStart: _parseTime(data['quietHoursStart']),
      quietHoursEnd: _parseTime(data['quietHoursEnd']),
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

/// The upcoming pickup a user actually cares about.
@immutable
class NextPickupInfo {
  const NextPickupInfo({
    required this.weekdayName,
    required this.category,
    required this.pickupAt,
  });

  /// e.g. "Monday"
  final String weekdayName;

  /// The waste category scheduled on [weekdayName].
  final String category;

  /// Fully-resolved DateTime for the upcoming pickup (defaults to 8:30 AM
  /// on the matching day).
  final DateTime pickupAt;

  Duration countdownFrom(DateTime now) => pickupAt.difference(now);
}

/// Loads and caches [PickupPrefs] for the signed-in user. Mirrors the
/// singleton+ChangeNotifier pattern used by [MunicipalService].
class PickupPrefsService extends ChangeNotifier {
  PickupPrefsService._();

  static final PickupPrefsService instance = PickupPrefsService._();

  static const String _settingsSubcollection = 'settings';
  static const String _docId = 'pickupPrefs';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  PickupPrefs _prefs = PickupPrefs.defaults();
  bool _initialized = false;

  PickupPrefs get prefs => _prefs;
  bool get isInitialized => _initialized;

  DocumentReference<Map<String, dynamic>>? _docRef() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _firestore
        .collection('users')
        .doc(uid)
        .collection(_settingsSubcollection)
        .doc(_docId);
  }

  /// Loads the current user's prefs from Firestore, falling back to
  /// defaults if nothing is stored yet (and silently ignoring errors so
  /// the rest of the app keeps working offline or signed-out).
  Future<void> load() async {
    final ref = _docRef();
    if (ref == null) {
      _prefs = PickupPrefs.defaults();
      _initialized = true;
      notifyListeners();
      return;
    }

    try {
      final snapshot = await ref.get();
      if (snapshot.exists && snapshot.data() != null) {
        _prefs = PickupPrefs.fromFirestore(snapshot.data()!);
      } else {
        _prefs = PickupPrefs.defaults();
      }
    } catch (error) {
      debugPrint('PickupPrefsService: load failed: $error');
      _prefs = PickupPrefs.defaults();
    } finally {
      _initialized = true;
      notifyListeners();
      unawaited(_rescheduleNotifications());
    }
  }

  /// Resets the cached state on sign-out so the next user doesn't see
  /// the previous one's prefs.
  void reset() {
    _prefs = PickupPrefs.defaults();
    _initialized = false;
    notifyListeners();
    unawaited(NotificationService.instance.cancelAll());
  }

  /// Persists [next] to Firestore and updates the in-memory cache.
  Future<void> update(PickupPrefs next) async {
    final ref = _docRef();
    _prefs = next;
    notifyListeners();
    unawaited(_rescheduleNotifications());
    if (ref == null) return;
    try {
      await ref.set(next.toFirestore(), SetOptions(merge: true));
    } catch (error) {
      debugPrint('PickupPrefsService: update failed: $error');
      rethrow;
    }
  }

  Future<void> _rescheduleNotifications() async {
    final schedule = MunicipalService.instance.weeklyPickupSchedule;
    if (schedule.isEmpty) return;
    await NotificationService.instance.rescheduleFrom(
      prefs: _prefs,
      schedule: schedule,
    );
  }

  /// Returns the next upcoming pickup the user cares about, based on
  /// [schedule] (weekday -> category). Returns null if no enabled
  /// category appears on the schedule.
  ///
  /// If [from] falls earlier than [defaultHour]:[defaultMinute] on a
  /// day that has a matching pickup, that same day is returned;
  /// otherwise the search rolls forward.
  NextPickupInfo? nextRelevantPickup(
    Map<String, String> schedule, {
    DateTime? from,
    int defaultHour = 8,
    int defaultMinute = 30,
  }) {
    if (_prefs.enabledCategories.isEmpty) return null;

    final current = from ?? DateTime.now();
    const weekdays = kWeekdayNames;

    for (var i = 0; i < 7; i++) {
      final dayIndex = (current.weekday - 1 + i) % 7;
      final dayName = weekdays[dayIndex];
      final category = schedule[dayName];
      if (category == null) continue;
      if (!_prefs.isEnabled(category)) continue;

      final candidateDate = DateTime(
        current.year,
        current.month,
        current.day + i,
        defaultHour,
        defaultMinute,
      );

      // Skip today if the pickup window has already passed.
      if (i == 0 && !candidateDate.isAfter(current)) continue;

      return NextPickupInfo(
        weekdayName: dayName,
        category: category,
        pickupAt: candidateDate,
      );
    }

    return null;
  }
}

// Private sentinel so copyWith can distinguish "not provided" from
// "explicitly null" for the nullable quiet-hours fields.
const Object _sentinel = Object();

String _formatTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? _parseTime(Object? value) {
  if (value is! String) return null;
  final parts = value.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  if (h < 0 || h > 23 || m < 0 || m > 59) return null;
  return TimeOfDay(hour: h, minute: m);
}
