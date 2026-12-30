import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/attendance_record.dart';

abstract interface class ReminderScheduler {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<void> syncReminders({
    required ReminderSettings settings,
    required Map<String, AttendanceRecord> recordsByDate,
    required DateTime now,
  });
  Future<void> sendTestNotification();
}

class NotificationService implements ReminderScheduler {
  static const String _channelId = 'daily_attendance_reminder';
  static const String _channelName = 'Daily Attendance Reminder';
  static const String _channelDesc =
      'Reminds you to mark office attendance if not yet marked today.';
  static const int _baseId = 1000;
  static const int _daysAhead = 30;
  static const int _testNotificationId = 9999;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('ic_notification');
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    final granted = await android.requestNotificationsPermission();
    return granted ?? true;
  }

  NotificationDetails _details() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
    );
    return const NotificationDetails(android: androidDetails);
  }

  @override
  Future<void> syncReminders({
    required ReminderSettings settings,
    required Map<String, AttendanceRecord> recordsByDate,
    required DateTime now,
  }) async {
    await initialize();
    // Always clear previous rolling reminders so marked days never notify.
    for (var i = 0; i < _daysAhead; i++) {
      await _plugin.cancel(id: _baseId + i);
    }
    if (!settings.enabled) return;

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (android != null) {
      final canExact = await android.canScheduleExactNotifications() ?? false;
      if (canExact) {
        scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
      }
    }

    final today = normalizeDate(now);
    final details = _details();
    var slot = 0;

    for (var offset = 0; offset < _daysAhead + 10 && slot < _daysAhead; offset++) {
      final targetDay = DateTime(today.year, today.month, today.day + offset);
      // Skip Sundays (auto holiday) and dates that already have a saved status.
      if (targetDay.weekday == DateTime.sunday) continue;
      final key = formatDateKey(targetDay);
      if (recordsByDate.containsKey(key)) continue;

      final scheduledLocal = tz.TZDateTime(
        tz.local,
        targetDay.year,
        targetDay.month,
        targetDay.day,
        settings.hour,
        settings.minute,
      );
      if (!scheduledLocal.isAfter(tz.TZDateTime.from(now, tz.local))) {
        continue;
      }

      await _plugin.zonedSchedule(
        id: _baseId + slot,
        title: 'Office Attendance Reminder',
        body: "Today's attendance is not marked yet. Tap to update it now.",
        scheduledDate: scheduledLocal,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
      );
      slot++;
    }
  }

  @override
  Future<void> sendTestNotification() async {
    await initialize();
    await _plugin.show(
      id: _testNotificationId,
      title: 'Office Attendance Reminder',
      body: 'Daily reminders are working properly on this device.',
      notificationDetails: _details(),
    );
  }
}

class NoOpReminderScheduler implements ReminderScheduler {
  const NoOpReminderScheduler();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> sendTestNotification() async {}

  @override
  Future<void> syncReminders({
    required ReminderSettings settings,
    required Map<String, AttendanceRecord> recordsByDate,
    required DateTime now,
  }) async {}
}
