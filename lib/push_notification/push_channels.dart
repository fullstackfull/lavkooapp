import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';

/// The kinds of notices an Android phone lets the customer silence one by one. The server names the one a push belongs to
/// (`App\Services\Notification\PartForAndroid`), by the same ids.
enum PushChannel {
  orders('orders', 'notices_of_orders'),
  chat('chat', 'notices_of_chat'),
  offers('offers', 'notices_of_offers');

  const PushChannel(this.id, this.words);

  final String id;

  /// The key of its name.
  final String words;

  static const RawResourceAndroidNotificationSound sound =
      RawResourceAndroidNotificationSound('notification');

  /// The one channel there was, whose name was that of the app.
  static const String _before = '6valley';

  static PushChannel of(NotificationBody push) => switch (push.type) {
        'chatting' => chat,
        'order' || 'wallet' => orders,
        _ => offers,
      };

  /// Makes the channels, under the names of the customer's language. Who had silenced the one of an earlier version is not disturbed by
  /// these.
  static Future<void> make(FlutterLocalNotificationsPlugin notices,
      {required String Function(String words) named}) async {
    final AndroidFlutterLocalNotificationsPlugin? android =
        notices.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    final AndroidNotificationChannel? before =
        (await android.getNotificationChannels())
            ?.where((channel) => channel.id == _before)
            .firstOrNull;
    for (final PushChannel channel in values) {
      await android.createNotificationChannel(AndroidNotificationChannel(
          channel.id, named(channel.words),
          importance: before?.importance ?? Importance.max, sound: sound));
    }
    if (before != null) {
      await android.deleteNotificationChannel(channelId: _before);
    }
  }
}
