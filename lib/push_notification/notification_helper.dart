import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:syriapharmacy/common/basewidget/demo_reset_dialog_widget.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/health/domain/services/notification_service.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/widgets/restock_bottom_sheet.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/helper/only_https.dart';
import 'package:syriapharmacy/helper/private_files.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/push_notification/launch_push.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/push_notification/push_channels.dart';
import 'package:syriapharmacy/push_notification/push_market_maintenance.dart';
import 'package:syriapharmacy/push_notification/push_storefront_target.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class NotificationHelper {
  // {is_read: 0, image: , body: new-messages.demo_data_is_being_reset_to_default., type: demo_reset, title: Demo reset alert, order_id: }

  /// An iPhone says nothing of a push while the app is open unless it is told to. An Android phone leaves it to [showNotification].
  static Future<void> showWhileOpen() =>
      FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
          alert: true, badge: true, sound: true);

  static bool _hasAsked = false;

  /// Asks the customer, once, whether the phone may show the notices of the shop, and tells the phone which kinds there are.
  static Future<void> askToShow(FlutterLocalNotificationsPlugin notices) async {
    if (_hasAsked) return;
    _hasAsked = true;
    try {
      await PushChannel.make(notices, named: _nameOfWords);
      await notices
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await notices
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (fault) {
      debugPrint('[push] the phone was not asked: $fault');
    }
  }

  static Future<void> initialize(
      FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin) async {
    var androidInitialize =
        const AndroidInitializationSettings('notification_icon');
    // The phone is asked whether it may show anything once the shop is seen: `askToShow`.
    var iOSInitialize = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: <DarwinNotificationCategory>[
          NotificationService.medicineButtonsOnIos
        ]);
    var initializationsSettings =
        InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
    flutterLocalNotificationsPlugin.initialize(
        settings: initializationsSettings,
        onDidReceiveNotificationResponse: (NotificationResponse load) async {
          try {
            NotificationBody payload;

            if (load.payload!.isNotEmpty) {
              payload = NotificationBody.fromJson(jsonDecode(load.payload!));
              LaunchPush.tellsItWasOpened(payload);
              // A push with no storefront to move to does not suspend here at all, so the routing below is reached in the same turn it
              // always was.
              final Future<void>? movingStorefront =
                  PushStorefrontTarget.enter(payload, Get.context);
              if (movingStorefront != null) {
                await movingStorefront;
              }
              if (LaunchPush.opensTheBasket(payload) ||
                  LaunchPush.opensItsLink(payload) ||
                  LaunchPush.opensTheOrderOfAGuest(payload,
                      context: Get.context)) {
                return;
              }
              if (payload.type == 'order') {
                RouterHelper.getOrderDetailsScreenRoute(
                    action: RouteAction.push,
                    orderId: payload.orderId!,
                    isNotification: true);
              } else if (payload.type == 'wallet') {
                RouterHelper.getWalletRoute(
                    action: RouteAction.push, isBackButtonExist: true);
              } else if (payload.type == 'chatting') {
                RouterHelper.getInboxScreenRoute(
                  action: RouteAction.push,
                  isBackButtonExist: true,
                  initIndex:
                      payload.messageKey == 'message_from_delivery_man' ? 0 : 1,
                  fromNotification: true,
                );
              } else if (payload.type == 'product_restock_update') {
                RouterHelper.getProductDetailsRoute(
                    action: RouteAction.push,
                    productId: int.tryParse('${payload.productId}'),
                    slug: payload.slug,
                    isNotification: true);
              } else {
                RouterHelper.getNotificationRoute(
                    action: RouteAction.push, fromNotification: true);
              }
            }
          } catch (_) {}
          return;
        });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      // The theme publish beacon is a sync trigger, not a message for the shopper: run the same
      // cheap version-check-then-fetch the app runs on resume, show nothing, and stop before any
      // notification path below can touch it.
      if (message.data['type'] == AppConstants.themeVersionChangedType) {
        try {
          await di.sl<DynamicThemeController>().sync();
        } catch (_) {}
        return;
      }

      if (message.data['type'] == "block") {
        Provider.of<AuthController>(Get.context!, listen: false)
            .clearSharedData();
        Provider.of<AddressController>(Get.context!, listen: false)
            .getAddressList();
        RouterHelper.getLoginRoute(action: RouteAction.pushNamedAndRemoveUntil);
      }

      if (message.data['type'] == 'referral_code_used') {
        await Provider.of<WalletController>(Get.context!, listen: false)
            .getTransactionList(1);
      }

      if (message.data['type'] == 'maintenance_mode') {
        // A market paused in maintenance does not set the platform flag the rest of this branch reads, so the server is re-asked which
        // markets are stopped BEFORE that read: the dashboard watches the controller and swaps in the market's own maintenance screen.
        // It comes first because `initConfig` below is not inside a try here, and a customer must be told their shop is shut even if
        // the platform config read fails. Null, and no suspension at all, in a build with storefronts off.
        final Future<void>? reaskingTheMarket =
            PushMarketMaintenance.reaskTheServer(Get.context);
        if (reaskingTheMarket != null) {
          await reaskingTheMarket;
        }

        final SplashController splashProvider =
            Provider.of<SplashController>(Get.context!, listen: false);
        await splashProvider.initConfig(Get.context!, null, null);

        ConfigModel? config =
            Provider.of<SplashController>(Get.context!, listen: false)
                .configModel;

        bool isMaintenanceRoute =
            Provider.of<SplashController>(Get.context!, listen: false)
                .isMaintenanceModeScreen();

        if (config?.maintenanceModeData?.maintenanceStatus == 1 &&
            (config?.maintenanceModeData?.selectedMaintenanceSystem
                    ?.customerApp ==
                1)) {
          RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
        } else if (config?.maintenanceModeData?.maintenanceStatus == 0 &&
            isMaintenanceRoute) {
          RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
        }
      }

      final bool opensASheet =
          message.data['type'] == 'product_restock_update' &&
              !Provider.of<RestockController>(Get.context!, listen: false)
                  .isBottomSheetOpen;

      // The page that takes the place of a shop being worked on, and the sheet of a product that is back, say it themselves. A push
      // without a notification of its own has its words among its data.
      if (message.data['type'] != 'maintenance_mode' && !opensASheet) {
        NotificationHelper.showNotification(message,
            flutterLocalNotificationsPlugin, message.notification == null);
      }

      if (opensASheet) {
        NotificationBody notificationBody = convertNotification(message.data);
        Provider.of<RestockController>(Get.context!, listen: false)
            .setBottomSheetOpen(true);
        final result = await showModalBottomSheet(
          context: Get.context!,
          isScrollControlled: true,
          backgroundColor:
              Theme.of(Get.context!).primaryColor.withValues(alpha: 0),
          builder: (con) =>
              RestockSheetWidget(notificationBody: notificationBody),
        );

        if (result == null) {
          Provider.of<RestockController>(Get.context!, listen: false)
              .setBottomSheetOpen(false);
        } else {}
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
      if (message.data['type'] == 'demo_reset') {
        showDialog(
            context: Get.context!,
            builder: (context) => const Dialog(
                backgroundColor: Colors.transparent,
                child: DemoResetDialogWidget()));
      }
      try {
        if (message.data.isNotEmpty) {
          NotificationBody notificationBody = convertNotification(message.data);
          LaunchPush.tellsItWasOpened(notificationBody);
          final Future<void>? movingStorefront =
              PushStorefrontTarget.enter(notificationBody, Get.context);
          if (movingStorefront != null) {
            await movingStorefront;
          }
          if (LaunchPush.opensTheBasket(notificationBody) ||
              LaunchPush.opensItsLink(notificationBody) ||
              LaunchPush.opensTheOrderOfAGuest(notificationBody,
                  context: Get.context)) {
            return;
          }
          if (notificationBody.type == 'order') {
            RouterHelper.getOrderDetailsScreenRoute(
                action: RouteAction.push,
                orderId: notificationBody.orderId!,
                isNotification: true);
          } else if (notificationBody.type == 'wallet') {
            RouterHelper.getWalletRoute(
                action: RouteAction.push, isBackButtonExist: true);
          } else if (notificationBody.type == 'notification') {
            RouterHelper.getNotificationRoute(
                action: RouteAction.push, fromNotification: true);
          } else if (notificationBody.type == 'chatting') {
            RouterHelper.getInboxScreenRoute(
              action: RouteAction.push,
              isBackButtonExist: true,
              fromNotification: true,
              initIndex:
                  notificationBody.messageKey == 'message_from_delivery_man'
                      ? 0
                      : 1,
            );
          } else if (notificationBody.type == 'product_restock_update') {
            RouterHelper.getProductDetailsRoute(
                action: RouteAction.push,
                productId: int.tryParse('${notificationBody.productId}'),
                slug: notificationBody.slug,
                isNotification: true);
          } else {
            RouterHelper.getNotificationRoute(
                action: RouteAction.push, fromNotification: true);
          }
        }
      } catch (_) {}

      if (message.data['type'] == 'maintenance_mode') {
        // A market paused in maintenance does not set the platform flag the rest of this branch reads, so the server is re-asked which
        // markets are stopped BEFORE that read: the dashboard watches the controller and swaps in the market's own maintenance screen.
        // It comes first because `initConfig` below is not inside a try here, and a customer must be told their shop is shut even if
        // the platform config read fails. Null, and no suspension at all, in a build with storefronts off.
        final Future<void>? reaskingTheMarket =
            PushMarketMaintenance.reaskTheServer(Get.context);
        if (reaskingTheMarket != null) {
          await reaskingTheMarket;
        }

        final SplashController splashProvider =
            Provider.of<SplashController>(Get.context!, listen: false);
        await splashProvider.initConfig(Get.context!, null, null);

        ConfigModel? config =
            Provider.of<SplashController>(Get.context!, listen: false)
                .configModel;

        bool isMaintenanceRoute =
            Provider.of<SplashController>(Get.context!, listen: false)
                .isMaintenanceModeScreen();

        if (config?.maintenanceModeData?.maintenanceStatus == 1 &&
            (config?.maintenanceModeData?.selectedMaintenanceSystem
                    ?.customerApp ==
                1)) {
          RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
        } else if (config?.maintenanceModeData?.maintenanceStatus == 0 &&
            isMaintenanceRoute) {
          RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
        }
      }
    });
  }

  static Future<void> showNotification(RemoteMessage message,
      FlutterLocalNotificationsPlugin fln, bool data) async {
    if (!Platform.isIOS) {
      String? title;
      String? body;
      String? orderID;
      String? image;
      NotificationBody notificationBody = convertNotification(message.data);
      if (data) {
        title = message.data['title'];
        body = message.data['body'];
        orderID = message.data['order_id'];
        image = (message.data['image'] != null &&
                message.data['image'].isNotEmpty)
            ? message.data['image'].startsWith('http')
                ? message.data['image']
                : '${AppConstants.baseUrl}/storage/app/public/notification/${message.data['image']}'
            : null;
      } else {
        title = message.notification?.title;
        body = message.notification?.body;
        orderID = message.notification?.titleLocKey;
        if (Platform.isAndroid) {
          image = (message.notification?.android?.imageUrl != null &&
                  message.notification!.android!.imageUrl!.isNotEmpty)
              ? message.notification!.android!.imageUrl!.startsWith('http')
                  ? message.notification!.android!.imageUrl
                  : '${AppConstants.baseUrl}/storage/app/public/notification/${message.notification?.android?.imageUrl}'
              : null;
        } else if (Platform.isIOS) {
          image = (message.notification?.apple?.imageUrl != null &&
                  message.notification!.apple!.imageUrl!.isNotEmpty)
              ? message.notification!.apple!.imageUrl!.startsWith('http')
                  ? message.notification?.apple?.imageUrl
                  : '${AppConstants.baseUrl}/storage/app/public/notification/${message.notification!.apple!.imageUrl}'
              : null;
        }
      }

      // One that says nothing is a sign for the app and not for the customer.
      if ((title ?? '').isEmpty && (body ?? '').isEmpty) return;

      if (image != null && image.isNotEmpty) {
        try {
          await showBigPictureNotificationHiddenLargeIcon(
              title, body, orderID, notificationBody, image, fln);
        } catch (e) {
          await showBigTextNotification(
              title, body ?? '', orderID, notificationBody, fln);
        }
      } else {
        await showBigTextNotification(
            title, body ?? '', orderID, notificationBody, fln);
      }
    }
  }

  static Future<void> showBigTextNotification(
          String? title,
          String body,
          String? orderID,
          NotificationBody? notificationBody,
          FlutterLocalNotificationsPlugin fln) =>
      _show(fln, notificationBody,
          title: title,
          body: body,
          style: BigTextStyleInformation(
            body,
            htmlFormatBigText: true,
            contentTitle: title,
            htmlFormatContentTitle: true,
          ));

  static Future<void> showBigPictureNotificationHiddenLargeIcon(
      String? title,
      String? body,
      String? orderID,
      NotificationBody? notificationBody,
      String image,
      FlutterLocalNotificationsPlugin fln) async {
    final String largeIconPath = await _downloadAndSaveFile(image, 'largeIcon');
    final String bigPicturePath =
        await _downloadAndSaveFile(image, 'bigPicture');

    await _show(fln, notificationBody,
        title: title,
        body: body,
        largeIcon: FilePathAndroidBitmap(largeIconPath),
        style: BigPictureStyleInformation(
          FilePathAndroidBitmap(bigPicturePath),
          hideExpandedLargeIcon: true,
          contentTitle: title,
          htmlFormatContentTitle: true,
          summaryText: body,
          htmlFormatSummaryText: true,
        ));
  }

  static Future<void> _show(
      FlutterLocalNotificationsPlugin fln, NotificationBody? push,
      {required String? title,
      required String? body,
      required StyleInformation style,
      FilePathAndroidBitmap? largeIcon}) {
    final PushChannel channel = PushChannel.of(push ?? NotificationBody());

    return fln.show(
        id: _numberOf(),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
          channel.id,
          _nameOf(channel),
          groupKey: groupOf(push),
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          sound: PushChannel.sound,
          styleInformation: style,
          largeIcon: largeIcon,
        )),
        payload: push == null ? null : jsonEncode(push.toJson()));
  }

  /// What belongs together on the screen of the phone: the notices of one order, those of the chat.
  @visibleForTesting
  static String groupOf(NotificationBody? push) => push?.type == 'order'
      ? 'order-${push?.orderId}'
      : PushChannel.of(push ?? NotificationBody()).id;

  static int _last = 0;

  /// A number of its own for every notice, so that it does not take the place of the one before it.
  static int _numberOf() {
    final int now = DateTime.now().millisecondsSinceEpoch & 0x3FFFFFFF;

    return _last = now > _last || _last - now > 1000 ? now : _last + 1;
  }

  static String _nameOf(PushChannel channel) => _nameOfWords(channel.words);

  static String _nameOfWords(String words) => Get.context == null
      ? AppConstants.appName
      : getTranslated(words, Get.context!) ?? AppConstants.appName;

  static Future<String> _downloadAndSaveFile(
      String url, String fileName) async {
    final Directory directory = await PrivateFiles.directory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(onlyHttps(url)));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  /// The message as the app reads it, whatever kind it is.
  ///
  /// The storefront is read ONCE, here, and not in the seven branches of [_bodyOf]: a branch that forgot it would quietly route a push
  /// about another market on whatever storefront the customer happens to be on, which is the defect this criterion exists to stop.
  static NotificationBody convertNotification(Map<String, dynamic> data) {
    final NotificationBody body = _bodyOf(data);
    body.storefront = NotificationBody.storefrontIn(data);
    body.opens = data['opens'];
    body.toldWhenOpened = data['told_when_opened'];
    body.link = NotificationBody.linkIn(data);

    return body;
  }

  static NotificationBody _bodyOf(Map<String, dynamic> data) {
    if (data['type'] == 'notification') {
      return NotificationBody(type: 'notification');
    } else if (data['type'] == 'order') {
      final int? orderId = int.tryParse('${data['order_id']}');
      // An order nobody can open is a notice.
      return orderId == null
          ? NotificationBody(type: 'notification')
          : NotificationBody(type: 'order', orderId: orderId);
    } else if (data['type'] == 'wallet') {
      return NotificationBody(type: 'wallet');
    } else if (data['type'] == 'block') {
      return NotificationBody(type: 'block');
    } else if (data['type'] == 'product_restock_update') {
      return NotificationBody(
          type: 'product_restock_update',
          title: data['title'],
          image: data['image'],
          productId: data['product_id'].toString(),
          slug: data['slug'],
          status: data['status']);
    } else if (data['type'] == 'referral_code_used') {
      return NotificationBody(
          type: 'referral_code_used',
          title: data['title'],
          messageKey: data['body'],
          image: data['image'],
          productId: data['product_id'].toString(),
          slug: data['slug'],
          status: data['status']);
    } else if (data['type'] == 'chatting' ||
        ('${data['type'] ?? ''}'.isEmpty && data['message_key'] != null)) {
      return NotificationBody(
          type: 'chatting', messageKey: data['message_key']);
    } else {
      // A kind this version does not know.
      return NotificationBody(type: 'notification');
    }
  }
}

@pragma('vm:entry-point')
Future<dynamic> myBackgroundMessageHandler(RemoteMessage message) async {
  // var androidInitialize = new AndroidInitializationSettings('notification_icon');
  // var iOSInitialize = new IOSInitializationSettings();
  // var initializationsSettings = new InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
  // FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  // flutterLocalNotificationsPlugin.initialize(initializationsSettings);
  // NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin, true);
}
