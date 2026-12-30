import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/health/domain/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (bool isExact, String mode) in <(bool, String)>[
    (true, 'exactAllowWhileIdle'),
    (false, 'inexactAllowWhileIdle'),
  ]) {
    test('a medicine is reminded of at its time (exact alarm: $isExact)',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final List<MethodCall> asked = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dexterous.com/flutter/local_notifications'),
              (call) async {
        asked.add(call);
        return call.method == 'canScheduleExactNotifications' ? isExact : null;
      });

      final DateTime when = DateTime.now().add(const Duration(hours: 3));
      await NotificationService().scheduleMedicationReminder(
          id: 7, title: 'Vitamin', body: 'One', scheduledDate: when);

      final Map<Object?, Object?> told =
          asked.last.arguments as Map<Object?, Object?>;
      final Map<Object?, Object?> look =
          told['platformSpecifics']! as Map<Object?, Object?>;
      expect(asked.last.method, 'zonedSchedule');
      expect(told['id'], 7);
      expect(told['title'], 'Vitamin');
      expect(look['scheduleMode'], mode);
      expect(look['channelId'], 'medication_channel');
      expect(<Object?>[
        for (final Object? it in look['actions']! as List<Object?>)
          (it as Map<Object?, Object?>)['id']
      ], <String>[
        'DISMISS',
        'OPEN'
      ]);
      expect(
          DateTime.parse('${told['scheduledDateTime']}Z')
              .difference(when.toUtc())
              .inSeconds,
          0);
    });
  }
}
