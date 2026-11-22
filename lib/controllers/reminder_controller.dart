import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class ReminderController extends ChangeNotifier {
  ReminderController() {
    unawaited(_setupNotifications());
  }

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static const int _reminderId = 1;
  static const int _quickReminderId = 2;

  bool _notificationsReady = false;
  bool _reminderOn = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 19, minute: 0);

  bool get notificationsReady => _notificationsReady;
  bool get reminderOn => _reminderOn;
  TimeOfDay get reminderTime => _reminderTime;

  String formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  void setReminderTime(TimeOfDay value) {
    _reminderTime = value;
    notifyListeners();
  }

  Future<void> _setupNotifications() async {
    try {
      tzdata.initializeTimeZones();
      final localZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localZone.identifier));

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
        macOS: DarwinInitializationSettings(),
      );

      await _notifications.initialize(settings: settings);

      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();

      final iOS = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await iOS?.requestPermissions(alert: true, badge: true, sound: true);

      _notificationsReady = true;
      notifyListeners();
    } catch (error) {
      debugPrint('Notificaciones no disponibles: $error');
    }
  }

  Future<String?> toggleReminder(bool enabled) async {
    if (!_notificationsReady) {
      return 'Las notificaciones no están disponibles en este equipo.';
    }

    if (!enabled) {
      await _notifications.cancel(id: _reminderId);
      _reminderOn = false;
      notifyListeners();
      return null;
    }

    return scheduleReminder();
  }

  Future<String?> scheduleReminder() async {
    try {
      final now = tz.TZDateTime.now(tz.local);
      var date = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        _reminderTime.hour,
        _reminderTime.minute,
      );

      if (!date.isAfter(now)) {
        date = date.add(const Duration(days: 1));
      }

      await _notifications.zonedSchedule(
        id: _reminderId,
        title: 'Hora de practicar',
        body: 'Abre MONOLITO BEATS y crea un beat nuevo.',
        scheduledDate: date,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'practice_reminder',
            'Recordatorio de práctica',
            channelDescription:
                'Aviso diario para practicar con MONOLITO BEATS',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      _reminderOn = true;
      notifyListeners();
      return 'Recordatorio activado a las ${formatTime(_reminderTime)}.';
    } catch (error) {
      debugPrint('No se pudo programar el recordatorio: $error');
      return 'Este dispositivo no permite recordatorios programados.';
    }
  }

  Future<String?> scheduleReminderInTenMinutes() async {
    if (!_notificationsReady) {
      return 'Las notificaciones no están disponibles en este equipo.';
    }

    try {
      await _notifications.zonedSchedule(
        id: _quickReminderId,
        title: 'Hora de practicar',
        body: 'Abre MONOLITO BEATS y crea un beat nuevo.',
        scheduledDate: tz.TZDateTime.now(tz.local)
            .add(const Duration(minutes: 10)),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'practice_reminder',
            'Recordatorio de práctica',
            channelDescription: 'Avisos para practicar con MONOLITO BEATS',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );

      return 'Recordatorio programado para dentro de 10 minutos.';
    } catch (error) {
      debugPrint('No se pudo programar el recordatorio: $error');
      return 'Este dispositivo no permite recordatorios programados.';
    }
  }
}
