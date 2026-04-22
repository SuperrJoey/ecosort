import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'municipal_service.dart';
import 'pickup_prefs_service.dart';

/// Schedules local pickup reminders based on [PickupPrefsService.prefs].
///
/// All notifications are local - no backend, no FCM. The plugin keeps
/// scheduled notifications alive across app restarts on both iOS and
/// Android.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'ecosort_pickup_reminders';
  static const String _channelName = 'Pickup reminders';
  static const String _channelDescription =
      'Reminders for upcoming waste pickups based on your saved preferences.';
  static const int _baseNotificationId = 7100;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();

      const androidInit =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
        macOS: iosInit,
      );
      await _plugin.initialize(settings);

      if (!kIsWeb && Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.requestNotificationsPermission();
      } else if (!kIsWeb && (Platform.isIOS || Platform.isMacOS)) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }

      _initialized = true;
    } catch (error) {
      debugPrint('NotificationService: init failed: $error');
    }
  }

  /// Cancels all previously-scheduled pickup reminders and schedules
  /// new ones based on [prefs] and the active [schedule]. Safe to call
  /// any time prefs change.
  Future<void> rescheduleFrom({
    required PickupPrefs prefs,
    required Map<String, String> schedule,
  }) async {
    if (!_initialized) {
      await init();
      if (!_initialized) return;
    }

    try {
      await _plugin.cancelAll();

      if (prefs.enabledCategories.isEmpty) return;

      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      );
      const iosDetails = DarwinNotificationDetails();
      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final now = DateTime.now();
      var notificationId = _baseNotificationId;

      // Schedule one notification per upcoming weekday (up to 7 days
      // out) that has a category the user opted into.
      for (var i = 0; i < 7; i++) {
        final weekdayIndex = (now.weekday - 1 + i) % 7;
        final dayName = kWeekdayNames[weekdayIndex];
        final category = schedule[dayName];
        if (category == null) continue;
        if (!prefs.isEnabled(category)) continue;

        final deliveryDay = prefs.remindDayBefore
            ? now.add(Duration(days: i - 1))
            : now.add(Duration(days: i));

        final deliveryAt = DateTime(
          deliveryDay.year,
          deliveryDay.month,
          deliveryDay.day,
          prefs.reminderTime.hour,
          prefs.reminderTime.minute,
        );
        if (!deliveryAt.isAfter(now)) continue;
        if (_isInQuietHours(deliveryAt, prefs)) continue;

        final body = prefs.remindDayBefore
            ? 'Tomorrow is $category pickup in your area.'
            : 'Today is $category pickup in your area.';

        await _plugin.zonedSchedule(
          notificationId++,
          'EcoSort pickup reminder',
          body,
          tz.TZDateTime.from(deliveryAt, tz.local),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    } catch (error) {
      debugPrint('NotificationService: reschedule failed: $error');
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }

  bool _isInQuietHours(DateTime when, PickupPrefs prefs) {
    final start = prefs.quietHoursStart;
    final end = prefs.quietHoursEnd;
    if (start == null || end == null) return false;

    final minutes = when.hour * 60 + when.minute;
    final startMin = start.hour * 60 + start.minute;
    final endMin = end.hour * 60 + end.minute;

    if (startMin == endMin) return false;
    if (startMin < endMin) {
      return minutes >= startMin && minutes < endMin;
    }
    // Wraps midnight (e.g. 22:00 -> 07:00).
    return minutes >= startMin || minutes < endMin;
  }
}
