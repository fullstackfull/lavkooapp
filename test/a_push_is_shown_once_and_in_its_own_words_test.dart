import 'package:firebase_messaging/firebase_messaging.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_messaging_platform_interface/firebase_messaging_platform_interface.dart'
    show FirebaseMessagingPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/domain/services/restock_service_interface.dart';
import 'package:syriapharmacy/features/restock/widgets/restock_bottom_sheet.dart';
import 'package:syriapharmacy/push_notification/notification_helper.dart';

import 'app_screen_harness.dart';

/// What the app shows of a push while the customer has it open. A push without a body stopped the app's listener, one that carried its
/// words among its data was not shown, and a product that is back was told twice: by its sheet and by a notification behind it.
void main() {
  late _Plugin plugin;

  setUpAll(() async {
    plugin = _Plugin();
    await NotificationHelper.initialize(plugin);
  });
  setUp(() => plugin.shown.clear());

  Future<RestockController> receive(WidgetTester tester, RemoteMessage message,
      {bool isASheetOpen = false}) async {
    final restock = RestockController(restockServiceInterface: _NobodyIsAsked())
      ..setBottomSheetOpen(isASheetOpen);
    await ScreenHarness.open(tester,
        screen: const Scaffold(),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<RestockController>.value(value: restock),
        ]);
    FirebaseMessagingPlatform.onMessage.add(message);
    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 400));
    }

    return restock;
  }

  testWidgets('its title and its body', (tester) async {
    await receive(
        tester,
        const RemoteMessage(
            data: <String, dynamic>{'type': 'wallet'},
            notification: RemoteNotification(title: 'Wallet', body: 'Filled')));

    expect(plugin.shown, <(String?, String?)>[('Wallet', 'Filled')]);
  });

  testWidgets('its title, where it has no body', (tester) async {
    await receive(
        tester,
        const RemoteMessage(
            data: <String, dynamic>{'type': 'wallet'},
            notification: RemoteNotification(title: 'Wallet')));

    expect(plugin.shown, <(String?, String?)>[('Wallet', '')]);
  });

  testWidgets('the words among its data, where it has no others',
      (tester) async {
    await receive(
        tester,
        const RemoteMessage(data: <String, dynamic>{
          'type': 'notification',
          'title': 'Balm',
          'body': 'Half the price',
        }));

    expect(plugin.shown, <(String?, String?)>[('Balm', 'Half the price')]);
  });

  testWidgets('nothing, where it says nothing', (tester) async {
    await receive(
        tester, const RemoteMessage(data: <String, dynamic>{'type': 'sign'}));

    expect(plugin.shown, isEmpty);
  });

  const back = RemoteMessage(data: <String, dynamic>{
    'type': 'product_restock_update',
    'title': 'Balm',
    'product_id': '7',
    'slug': 'balm',
    'status': 'product_restocked',
  }, notification: RemoteNotification(title: 'Balm', body: 'Is back'));

  testWidgets('a product that is back is told by its sheet alone',
      (tester) async {
    await receive(tester, back);

    expect(find.byType(RestockSheetWidget), findsOneWidget);
    expect(plugin.shown, isEmpty);
  });

  testWidgets('and by a notification where a sheet is open already',
      (tester) async {
    await receive(tester, back, isASheetOpen: true);

    expect(find.byType(RestockSheetWidget), findsNothing);
    expect(plugin.shown, <(String?, String?)>[('Balm', 'Is back')]);
  });
}

class _NobodyIsAsked extends Fake implements RestockServiceInterface {}

class _Plugin extends Fake implements FlutterLocalNotificationsPlugin {
  final List<(String?, String?)> shown = <(String?, String?)>[];

  @override
  T? resolvePlatformSpecificImplementation<
          T extends FlutterLocalNotificationsPlatform>() =>
      null;

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async =>
      true;

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async =>
      shown.add((title, body));
}
