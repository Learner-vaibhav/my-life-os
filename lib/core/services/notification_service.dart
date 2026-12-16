import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class PlatformNotificationCapabilities {
  const PlatformNotificationCapabilities({
    required this.notificationsAllowed,
    required this.exactAlarmsGuaranteed,
    required this.warningMessage,
  });

  final bool notificationsAllowed;
  final bool exactAlarmsGuaranteed;
  final String? warningMessage;
}

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const linuxInit = LinuxInitializationSettings(defaultActionName: 'Open');

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
      linux: linuxInit,
    );

    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  Future<PlatformNotificationCapabilities> checkAndRequestPermissions() async {
    if (kIsWeb) {
      return const PlatformNotificationCapabilities(
        notificationsAllowed: false,
        exactAlarmsGuaranteed: false,
        warningMessage: 'Web runtime cannot guarantee background OS alarms.',
      );
    }

    await initialize();

    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted =
          await androidImpl?.requestNotificationsPermission() ?? true;
      final exactAllowed =
          await androidImpl?.canScheduleExactNotifications() ?? false;
      if (!exactAllowed) {
        await androidImpl?.requestExactAlarmsPermission();
      }
      final recheckExact =
          await androidImpl?.canScheduleExactNotifications() ?? false;

      if (!granted) {
        return const PlatformNotificationCapabilities(
          notificationsAllowed: false,
          exactAlarmsGuaranteed: false,
          warningMessage:
              'Android notification permission is disabled. Enable it in System Settings.',
        );
      }
      if (!recheckExact) {
        return const PlatformNotificationCapabilities(
          notificationsAllowed: true,
          exactAlarmsGuaranteed: false,
          warningMessage:
              'Android Exact Alarms permission is restricted or OEM battery optimization is active. Reminders may be delayed by OS Doze mode.',
        );
      }
      return const PlatformNotificationCapabilities(
        notificationsAllowed: true,
        exactAlarmsGuaranteed: true,
        warningMessage: null,
      );
    }

    if (Platform.isWindows) {
      return const PlatformNotificationCapabilities(
        notificationsAllowed: true,
        exactAlarmsGuaranteed: false,
        warningMessage:
            'Windows Desktop delivers notifications while MY LIFE OS is running or minimized. Background delivery when closed requires MSIX package registration.',
      );
    }

    return const PlatformNotificationCapabilities(
      notificationsAllowed: true,
      exactAlarmsGuaranteed: false,
      warningMessage: 'Delivery subject to OS power management rules.',
    );
  }

  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
    bool playSound = true,
    bool vibrate = true,
  }) async {
    if (kIsWeb) return;
    await initialize();

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'my_life_os_reminders',
        'Routine & Task Reminders',
        channelDescription: 'Scheduled activity alerts for MY LIFE OS',
        importance: Importance.max,
        priority: Priority.high,
        playSound: playSound,
        enableVibration: vibrate,
      ),
    );
    await _plugin.show(id, title, body, details);
  }

  Future<void> scheduleReminder({
    required int notificationId,
    required String title,
    required String body,
    required DateTime triggerTime,
    bool playSound = true,
    bool vibrate = true,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    await initialize();

    if (triggerTime.isBefore(DateTime.now())) return;
    final scheduledTz = tz.TZDateTime.from(triggerTime, tz.local);

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'my_life_os_reminders',
        'Routine & Task Reminders',
        channelDescription: 'Scheduled activity alerts for MY LIFE OS',
        importance: Importance.max,
        priority: Priority.high,
        playSound: playSound,
        enableVibration: vibrate,
      ),
    );

    await _plugin.zonedSchedule(
      notificationId,
      title,
      body,
      scheduledTz,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelReminder(int notificationId) async {
    if (kIsWeb) return;
    await _plugin.cancel(notificationId);
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
