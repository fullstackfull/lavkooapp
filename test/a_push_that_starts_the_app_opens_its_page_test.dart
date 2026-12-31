import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/push_notification/launch_push.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/push_notification/notification_helper.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'the_app_as_it_starts.dart';

/// A push whose touch starts the closed app opens what it is about, after the start screen.
void main() {
  NotificationBody push(Map<String, dynamic> data) =>
      NotificationHelper.convertNotification(data);

  /// The page the start ends on. Which page it is, is asked here; the pages themselves have files of their own, so one that finds no
  /// controller is of no matter.
  Future<Uri> whereItOpens(WidgetTester tester,
      {NotificationBody? by,
      bool isACustomer = false,
      bool wasClosedBefore = false}) async {
    final AppDatabase kept = TheAppAsItStarts.anEmptyDatabase();
    if (wasClosedBefore) {
      await runZonedGuarded(
          () => TheAppAsItStarts.on(tester, TheShop(),
              kept: kept,
              device: const <String, Object>{AppConstants.intro: false}),
          (_, __) {});
      expect(
          RouterHelper.goRoutes.state.uri.path, RouterHelper.maintenanceScreen);
      await tester.pumpWidget(const SizedBox.shrink());
      await TheAppAsItStarts.outlastTheOpening(tester);
      tester.takeException();
    }
    await runZonedGuarded(
        () => TheAppAsItStarts.on(
              tester,
              TheShop()..isOpen = true,
              push: by,
              kept: kept,
              device: <String, Object>{
                AppConstants.intro: false,
                AppConstants.guestId: '7',
                if (isACustomer) AppConstants.userLoginToken: 'a-token',
              },
            ),
        (_, __) {});
    final Uri page = RouterHelper.goRoutes.state.uri;
    await tester.pumpWidget(const SizedBox.shrink());
    await TheAppAsItStarts.outlastTheOpening(tester);
    tester.takeException();
    return page;
  }

  final Map<String, Map<String, dynamic>> pushes =
      <String, Map<String, dynamic>>{
    'order': <String, dynamic>{'type': 'order', 'order_id': '4217'},
    'chat': <String, dynamic>{
      'type': 'chatting',
      'message_key': 'message_from_delivery_man'
    },
    'wallet': <String, dynamic>{'type': 'wallet'},
    'product': <String, dynamic>{
      'type': 'product_restock_update',
      'product_id': '12',
      'slug': 'a-cream'
    },
    'notice': <String, dynamic>{'type': 'notification'},
    'basket that was left': <String, dynamic>{
      'type': 'notification',
      'opens': 'cart'
    },
    'kind this version does not know': <String, dynamic>{'type': 'new_thing'},
    'order without a number': <String, dynamic>{'type': 'order'},
  };

  for (final bool isACustomer in <bool>[true, false]) {
    group(isACustomer ? 'for a customer' : 'for a guest', () {
      final Map<String, String> pages = <String, String>{
        'order': isACustomer
            ? '${RouterHelper.orderDetailsScreen}?orderId=4217'
            : '${RouterHelper.trackOrder}?order_id=4217',
        'chat': '${RouterHelper.inboxScreen}?initIndex=0',
        'wallet': RouterHelper.walletScreen,
        'product': '${RouterHelper.productDetailsScreen}?id=12&slug=a-cream',
        'notice': RouterHelper.notificationScreen,
        'basket that was left': RouterHelper.cartScreen,
        'kind this version does not know': RouterHelper.notificationScreen,
        'order without a number': RouterHelper.notificationScreen,
      };
      for (final MapEntry<String, String> page in pages.entries) {
        testWidgets('the push of a ${page.key} opens its page',
            (WidgetTester tester) async {
          final Uri opened = await whereItOpens(tester,
              by: push(pushes[page.key]!), isACustomer: isACustomer);
          final Uri wanted = Uri.parse(page.value);

          expect(opened.path, wanted.path);
          wanted.queryParameters.forEach((String key, String value) =>
              expect(opened.queryParameters[key], value, reason: key));
          expect(LaunchPush.body, isNull, reason: 'it is opened once');
        });
      }

      testWidgets('a push opens its page when the shop has just opened again',
          (WidgetTester tester) async {
        final Uri opened = await whereItOpens(tester,
            by: push(pushes['order']!),
            isACustomer: isACustomer,
            wasClosedBefore: true);
        expect(opened.path, Uri.parse(pages['order']!).path);
      });

      testWidgets('a start without a push opens the front page',
          (WidgetTester tester) async {
        expect((await whereItOpens(tester, isACustomer: isACustomer)).path,
            RouterHelper.dashboardScreen);
      });
    });
  }

  test('the page a push leads to is not the address that counts its opening',
      () {
    final counted = NotificationBody.fromJson(const {
      'type': 'order',
      'told_when_opened': 'https://shop.test/message/7'
    });
    expect(counted.link, isNull);
    expect(LaunchPush.opensItsLink(counted), isFalse);
    expect(NotificationBody.fromJson(counted.toJson()).toldWhenOpened,
        'https://shop.test/message/7');
  });

  test('only the shop itself is told that a push was opened', () {
    const shop = 'https://shop.test';
    expect(
        LaunchPush.addressToTell('https://shop.test/message/7?signature=a',
                shop: shop)
            ?.path,
        '/message/7');
    for (final other in [
      null,
      '',
      'http://shop.test/message/7',
      'https://elsewhere.test/message/7'
    ]) {
      expect(LaunchPush.addressToTell(other, shop: shop), isNull);
    }
  });

  test('a notice the app showed itself is read when it started the app',
      () async {
    final NotificationBody? body = await LaunchPush.read(_Notices(
        jsonEncode(NotificationBody(type: 'order', orderId: 9).toJson())));
    expect(body?.type, 'order');
    expect(body?.orderId, 9);

    expect(await LaunchPush.read(_Notices('not a message')), isNull);
    expect(await LaunchPush.read(_Notices(null)), isNull);
  });
}

class _Notices implements FlutterLocalNotificationsPlugin {
  _Notices(this.payload);

  final String? payload;

  @override
  Future<NotificationAppLaunchDetails?>
      getNotificationAppLaunchDetails() async =>
          NotificationAppLaunchDetails(true,
              notificationResponse: NotificationResponse(
                  notificationResponseType:
                      NotificationResponseType.selectedNotification,
                  payload: payload));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
