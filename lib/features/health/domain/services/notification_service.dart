import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:syriapharmacy/main.dart';
import 'package:timezone/timezone.dart' as tz;

/// The reminders of the health pages, on the one package the app shows its notices with.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const String _taken = 'تم تناول الدواء';
  static const String _open = 'فتح التطبيق';
  static const String _medicineOnIos = 'medication_reminder';

  /// The buttons of a reminder on iOS, which have to be known when the notices are set up.
  static final DarwinNotificationCategory medicineButtonsOnIos =
      DarwinNotificationCategory(_medicineOnIos,
          actions: <DarwinNotificationAction>[
        DarwinNotificationAction.plain('DISMISS', _taken),
        DarwinNotificationAction.plain('OPEN', _open,
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground
            }),
      ]);

  static const NotificationDetails _medicine = NotificationDetails(
    android: AndroidNotificationDetails(
      'medication_channel',
      'Medication Alarms',
      channelDescription: 'Critical alarms for medication',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      color: Color(0xFFBA000D),
      ongoing: true,
      autoCancel: false,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction('DISMISS', _taken),
        AndroidNotificationAction('OPEN', _open, showsUserInterface: true),
      ],
    ),
    iOS: DarwinNotificationDetails(categoryIdentifier: _medicineOnIos),
  );

  static const NotificationDetails _tip = NotificationDetails(
    android: AndroidNotificationDetails(
      'health_reminders',
      'Health Reminders',
      channelDescription:
          'Notification channel for health and medication reminders',
      importance: Importance.high,
      priority: Priority.high,
      onlyAlertOnce: true,
      color: Color(0xFF9D50BB),
      styleInformation: BigTextStyleInformation(''),
    ),
    iOS: DarwinNotificationDetails(),
  );

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> requestPermissions() async {
    if (kIsWeb) return;

    await _android?.requestNotificationsPermission();
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// To the minute where the phone allows this app an exact alarm, else as near to it as the phone wakes.
  Future<void> scheduleMedicationReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (kIsWeb) return;

    final bool isExact =
        await _android?.canScheduleExactNotifications() ?? false;
    await flutterLocalNotificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      // A moment, so the zone it is written in is of no matter.
      scheduledDate: tz.TZDateTime.from(scheduledDate, tz.UTC),
      notificationDetails: _medicine,
      androidScheduleMode: isExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> showHealthTip({
    required int id,
    required String title,
    required String body,
  }) =>
      flutterLocalNotificationsPlugin.show(
          id: id, title: title, body: body, notificationDetails: _tip);
}
