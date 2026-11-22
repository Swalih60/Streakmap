import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';

/// Local, on-device reminders. No push server involved.
class Reminders {
  Reminders._();
  static final instance = Reminders._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (!(Platform.isIOS || Platform.isAndroid)) return;
    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      try {
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Reminders init failed: $e');
    }
  }

  Future<bool> requestPermission() async {
    if (!_ready) return false;
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: false, sound: true) ??
        false;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'habit_reminders',
      'Habit reminders',
      channelDescription: 'Daily reminders for your habits',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> cancelFor(Habit h) async {
    if (!_ready) return;
    for (var d = 0; d <= 7; d++) {
      await _plugin.cancel(id: h.notificationBase * 10 + d);
    }
  }

  /// (Re)schedules the reminder for [h] on each of its scheduled weekdays.
  Future<void> scheduleFor(Habit h) async {
    if (!_ready) return;
    await cancelFor(h);
    final minutes = h.reminderMinutes;
    if (minutes == null || h.archived) return;
    final now = tz.TZDateTime.now(tz.local);
    final title = '${h.emoji} ${h.name}';
    const body = 'Keep your streak going — tap to check in.';

    tz.TZDateTime next(int? weekday) {
      var t = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        minutes ~/ 60,
        minutes % 60,
      );
      while (t.isBefore(now) || (weekday != null && t.weekday != weekday)) {
        t = tz.TZDateTime(
          tz.local,
          t.year,
          t.month,
          t.day + 1,
          t.hour,
          t.minute,
        );
      }
      return t;
    }

    try {
      if (h.days.isEmpty) {
        await _plugin.zonedSchedule(
          id: h.notificationBase * 10,
          scheduledDate: next(null),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: title,
          body: body,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } else {
        for (final wd in h.days) {
          await _plugin.zonedSchedule(
            id: h.notificationBase * 10 + wd,
            scheduledDate: next(wd),
            notificationDetails: _details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: title,
            body: body,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      }
    } catch (e) {
      debugPrint('Scheduling reminder failed: $e');
    }
  }

  Future<void> rescheduleAll(Iterable<Habit> habits) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    for (final h in habits) {
      await scheduleFor(h);
    }
  }
}
