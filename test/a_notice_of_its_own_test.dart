import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;
import 'package:syriapharmacy/push_notification/launch_push.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/push_notification/notification_helper.dart';
import 'package:syriapharmacy/push_notification/push_channels.dart';

typedef _Shown = ({int id, String channel, String? group, String? payload});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Plugin plugin;

  setUp(() async {
    plugin = _Plugin();
    await NotificationHelper.initialize(plugin);
  });

  Future<void> show(Map<String, dynamic> data) =>
      NotificationHelper.showNotification(
          RemoteMessage(data: {'title': 'A', 'body': 'B', ...data}),
          plugin,
          true);

  test('a later notice does not take the place of an earlier one', () async {
    for (var one = 0; one < 5; one++) {
      await show({'type': 'order', 'order_id': '41'});
    }
    await show({'type': 'order', 'order_id': '42'});
    await show({'type': 'chatting'});

    expect(plugin.shown.map((one) => one.id).toSet(), hasLength(7));
    expect(plugin.shown.map((one) => one.group).toSet(),
        {'order-41', 'order-42', 'chat'});
  });

  test('each kind goes over its own channel, one not known yet as an offer',
      () async {
    for (final type in ['order', 'wallet', 'chatting', 'something_new']) {
      await show({'type': type, 'order_id': '41'});
    }

    expect(plugin.shown.map((one) => one.channel),
        ['orders', 'orders', 'chat', 'offers']);
  });

  test('the three are made at the start, and the manifest names one of them',
      () async {
    final android = _Android();
    await PushChannel.make(_Plugin(android), named: (words) => words);

    expect(android.made, ['orders', 'chat', 'offers']);
    expect(android.deleted, isEmpty);
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(
        RegExp(r'default_notification_channel_id"\s*android:value="(\w+)"')
            .firstMatch(manifest)
            ?.group(1),
        isIn(android.made));
  });

  test(
      'who silenced the one channel there was is not disturbed by the new ones',
      () async {
    final android = _Android(before: Importance.none);
    await PushChannel.make(_Plugin(android), named: (words) => words);

    expect(android.importances.toSet(), {Importance.none});
    expect(android.deleted, ['6valley']);
  });

  test('an iPhone is told to show what comes while the app is open', () async {
    expect(File('lib/main.dart').readAsStringSync(),
        contains('NotificationHelper.showWhileOpen'));
  });

  group('touched', () {
    late GoRouter routes;

    Future<void> open(WidgetTester tester) async {
      Widget page(String name) => Scaffold(body: Text(name));
      routes = GoRouter(
          navigatorKey: navigatorKey,
          initialLocation: '/cart',
          routes: [
            GoRoute(path: '/cart', builder: (_, __) => page('the cart')),
            GoRoute(
                path: RouterHelper.notificationScreen,
                builder: (_, __) => page('the notices')),
            GoRoute(
                path: RouterHelper.inboxScreen,
                builder: (_, __) => page('the inbox')),
            GoRoute(
                path: RouterHelper.deepLinkGateway,
                builder: (_, state) =>
                    page('leads to ${state.uri.queryParameters.values}')),
          ]);
      await tester.pumpWidget(MaterialApp.router(routerConfig: routes));
      await tester.pumpAndSettle();
    }

    testWidgets('it opens over the page that is open', (tester) async {
      await open(tester);
      plugin.touch(NotificationBody(type: 'chatting'));
      await tester.pumpAndSettle();
      expect(find.text('the inbox'), findsOneWidget);

      routes.pop();
      await tester.pumpAndSettle();
      expect(find.text('the cart'), findsOneWidget);
    });

    testWidgets('a kind not known yet opens the list of notices',
        (tester) async {
      await open(tester);
      plugin.touch(NotificationBody(type: 'something_new'));
      await tester.pumpAndSettle();
      expect(find.text('the notices'), findsOneWidget);
    });

    testWidgets('one with a page of its own opens that page', (tester) async {
      await open(tester);
      final push = NotificationHelper.convertNotification({
        'type': 'notification',
        'link': 'https://shop.test/product/balm',
      });
      expect(push.link, 'https://shop.test/product/balm');
      expect(LaunchPush.opensItsLink(push), isTrue);
      await tester.pumpAndSettle();
      expect(find.textContaining('product/balm'), findsOneWidget);
    });
  });
}

class _Plugin extends Fake implements FlutterLocalNotificationsPlugin {
  _Plugin([this.android]);

  final _Android? android;
  final List<_Shown> shown = <_Shown>[];
  DidReceiveNotificationResponseCallback? _onTouch;

  void touch(NotificationBody push) => _onTouch!(NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotification,
      payload: jsonEncode(push.toJson())));

  @override
  T? resolvePlatformSpecificImplementation<
          T extends FlutterLocalNotificationsPlatform>() =>
      android is T ? android as T : null;

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async {
    _onTouch = onDidReceiveNotificationResponse;
    return true;
  }

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async =>
      shown.add((
        id: id,
        channel: notificationDetails!.android!.channelId,
        group: notificationDetails.android!.groupKey,
        payload: payload,
      ));
}

class _Android extends Fake implements AndroidFlutterLocalNotificationsPlugin {
  _Android({this.before});

  final Importance? before;
  final List<String> made = <String>[];
  final List<Importance> importances = <Importance>[];
  final List<String> deleted = <String>[];

  @override
  Future<List<AndroidNotificationChannel>?> getNotificationChannels() async => [
        if (before case final before?)
          AndroidNotificationChannel('6valley', '6valley', importance: before),
      ];

  @override
  Future<void> createNotificationChannel(
      AndroidNotificationChannel notificationChannel) async {
    made.add(notificationChannel.id);
    importances.add(notificationChannel.importance);
  }

  @override
  Future<void> deleteNotificationChannel({required String channelId}) async =>
      deleted.add(channelId);
}
