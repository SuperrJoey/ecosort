import 'package:flutter/material.dart';

import '../services/municipal_service.dart';

/// Default city the app boots into. Kept as a const so it can be referenced
/// from widget trees without needing a Firestore round-trip.
const String currentCity = 'Manipal';

/// Bundled fallback rules used when the Firestore policy document is
/// unavailable (first launch, offline, permission denied). [MunicipalService]
/// also uses these values to seed a brand new Firestore on first run.
const Map<String, Map<String, String>> municipalRulesByCity = {
  'Manipal': {
    'Plastic Waste': 'Dispose in dry waste bin. Pickup: Monday & Thursday.',
    'Paper Waste': 'Tie and keep dry. Pickup: Monday (dry waste route).',
    'Organic Waste': 'Use green bin. Daily pickup from 7:00 AM to 10:00 AM.',
    'E-Waste': 'Drop at e-waste center near MIT Gate every Friday.',
    'Hazardous Waste': 'Use red safety bag. Municipal pickup every Saturday.',
  },
};

/// Bundled fallback weekly pickup schedule.
const Map<String, String> weeklyPickupScheduleFallback = {
  'Monday': 'Paper Waste',
  'Tuesday': 'Organic Waste',
  'Wednesday': 'Organic Waste',
  'Thursday': 'Plastic Waste',
  'Friday': 'E-Waste',
  'Saturday': 'Hazardous Waste',
  'Sunday': 'Organic Waste',
};

/// Live schedule that reflects whatever [MunicipalService] currently holds.
///
/// Existing screens read this as a plain map, so we route it through the
/// service while falling back to the bundled constants until init completes.
Map<String, String> get weeklyPickupSchedule {
  if (MunicipalService.instance.isInitialized) {
    return MunicipalService.instance.weeklyPickupSchedule;
  }
  return weeklyPickupScheduleFallback;
}

String todayName([DateTime? now]) {
  final current = now ?? DateTime.now();
  return kWeekdayNames[current.weekday - 1];
}

String pickupForDay(String day) {
  return MunicipalService.instance.pickupForDay(day);
}

String pickupForToday() {
  return MunicipalService.instance.pickupForToday();
}

String instructionForCity({
  required String city,
  required String category,
  required String fallback,
}) {
  // The service is city-scoped to whatever was loaded in init(); if the
  // caller asks for a different city we still respect the active policy
  // rather than the bundled map, since the service is the source of truth.
  if (city == MunicipalService.instance.currentCity) {
    return MunicipalService.instance.instructionForCategory(
      category,
      fallbackText: fallback,
    );
  }
  return municipalRulesByCity[city]?[category] ?? fallback;
}

String nextPickupDayForCategory(String category, [DateTime? from]) {
  return MunicipalService.instance.nextPickupDayForCategory(category, from);
}

Color colorForWasteType(String category) {
  final normalized = category.toLowerCase();
  if (normalized.contains('organic')) return const Color(0xFF2E7D32);
  if (normalized.contains('plastic')) return const Color(0xFF1E88E5);
  if (normalized.contains('paper')) return const Color(0xFFF9A825);
  if (normalized.contains('hazardous')) return const Color(0xFFC62828);
  if (normalized.contains('e-waste')) return const Color(0xFF6A1B9A);
  return const Color(0xFF607D8B);
}

IconData iconForWasteType(String category) {
  final normalized = category.toLowerCase();
  if (normalized.contains('organic')) return Icons.eco_rounded;
  if (normalized.contains('plastic')) return Icons.local_drink_rounded;
  if (normalized.contains('paper')) return Icons.description_rounded;
  if (normalized.contains('hazardous')) return Icons.warning_amber_rounded;
  if (normalized.contains('e-waste')) return Icons.memory_rounded;
  return Icons.delete_outline_rounded;
}
