import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/push_notification/notification_helper.dart';

/// The push whose touch started the app. The start screen opens what it is about, once the shop is there and nothing stands before it.
class LaunchPush {
  const LaunchPush._();

  /// What waits to be opened. The start screen takes it away with it.
  static NotificationBody? body;

  /// The push the app was started with: one the phone showed, or one the app showed itself before it was closed. Null for every other start,
  /// and for one that cannot be read.
  static Future<NotificationBody?> read(
      FlutterLocalNotificationsPlugin notices) async {
    try {
      final RemoteMessage? message =
          await FirebaseMessaging.instance.getInitialMessage();
      if (message != null) {
        return NotificationHelper.convertNotification(message.data);
      }
    } catch (_) {}
    try {
      final NotificationAppLaunchDetails? start =
          await notices.getNotificationAppLaunchDetails();
      final String? told = start?.notificationResponse?.payload;
      if ((start?.didNotificationLaunchApp ?? false) &&
          told != null &&
          told.isNotEmpty) {
        return NotificationBody.fromJson(jsonDecode(told));
      }
    } catch (_) {}
    return null;
  }

  /// Opens the page the sender of the push chose, over the page that is open. False for a push without one.
  static bool opensItsLink(NotificationBody body,
      {RouteAction action = RouteAction.push}) {
    final String? link = body.link;
    if (link == null) return false;

    RouterHelper.getDeepLinkRoute(action: action, link: link);
    return true;
  }

  /// Opens the order of somebody who is not signed in, which is followed on the page that asks for the telephone it was placed with. False
  /// for every other push, and for a customer, whose order opens as it is.
  static bool opensTheOrderOfAGuest(NotificationBody body,
      {BuildContext? context, RouteAction action = RouteAction.push}) {
    if (body.type != 'order' || !_isAGuest(context)) return false;

    RouterHelper.getGuestTrackOrderRoute(
        action: action, orderId: '${body.orderId}');
    return true;
  }

  static bool _isAGuest(BuildContext? context) {
    try {
      return !Provider.of<AuthController>(context!, listen: false).isLoggedIn();
    } catch (_) {
      return false;
    }
  }
}
