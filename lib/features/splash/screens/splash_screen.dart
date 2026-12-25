import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/helper/network_info.dart';
import 'package:syriapharmacy/features/splash/widgets/launch_transition_widget.dart';
import 'package:syriapharmacy/features/splash/widgets/lavkoo_launch.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/push_notification/push_storefront_target.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/update_gate.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  final NotificationBody? body;
  const SplashScreen({super.key, this.body});

  @override
  SplashScreenState createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen> {
  final GlobalKey<ScaffoldMessengerState> _globalKey = GlobalKey();
  // late StreamSubscription<ConnectivityResult> _onConnectivityChanged;

  /// Resolves when this screen has been replaced by the shopper's destination —
  /// which is precisely the moment the app is ready and the next screen exists
  /// underneath the opening.
  final Completer<void> _appReady = Completer<void>();

  /// The launch sequence, held in the root overlay rather than in this route.
  ///
  /// Concept 3A ends by shrinking its dark cover into the very gradient the home
  /// header wears, over the real screen — so the sequence has to outlive the
  /// route that started it. Drawing it inside this route instead would make the
  /// replacement a hard cut, which is the one thing the handover exists to
  /// prevent.
  OverlayEntry? _launchOverlay;

  @override
  void initState() {
    super.initState();

    // bool firstTime = true;
    // _onConnectivityChanged = Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
    //   if(!firstTime) {
    //     bool isNotConnected = result != ConnectivityResult.wifi && result != ConnectivityResult.mobile;
    //     isNotConnected ? const SizedBox() : ScaffoldMessenger.of(context).hideCurrentSnackBar();
    //     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    //       backgroundColor: isNotConnected ? Colors.red : Colors.green,
    //       duration: Duration(seconds: isNotConnected ? 6000 : 3),
    //       content: Text(isNotConnected ? getTranslated('no_connection', context)! : getTranslated('connected', context)!,
    //         textAlign: TextAlign.center)));
    //     if(!isNotConnected) {
    //       _route();
    //     }
    //   }
    //   firstTime = false;
    // });

    // The launch sequence decides WHEN Home appears; the config work starts
    // now so a fast device is not made to wait out a fixed delay.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showLaunchOverlay();
      _route();
    });
  }

  @override
  void dispose() {
    // This route being replaced IS the readiness signal: the destination is
    // mounted, and the opening may hand the screen over to it.
    if (!_appReady.isCompleted) {
      _appReady.complete();
    }
    super.dispose();
    // _onConnectivityChanged.cancel();
  }

  void _showLaunchOverlay() {
    final OverlayState? overlay =
        Navigator.maybeOf(context, rootNavigator: true)?.overlay;
    if (overlay == null || _launchOverlay != null) {
      return;
    }
    _launchOverlay = OverlayEntry(
      // No backdrop of its own: the sequence's gradient block starts full-height
      // and shrinks, and what it uncovers has to be the screen underneath — an
      // opaque layer here would hide exactly what the handover is revealing.
      builder: (_) => WornLook.look == null
          ? LaunchTransitionWidget(
        appReady: _appReady.future,
        onFinished: _removeLaunchOverlay,
      )
          : LavkooLaunch(
        appReady: _appReady.future,
        onFinished: _removeLaunchOverlay,
      ),
    );
    overlay.insert(_launchOverlay!);

    // Insurance, not choreography: an opening that somehow never reported
    // finished would leave an opaque layer over the whole app. Nothing may
    // outlive its own sequence by this much.
    Future.delayed(const Duration(seconds: 20), _removeLaunchOverlay);
  }

  void _removeLaunchOverlay() {
    _launchOverlay?.remove();
    _launchOverlay = null;
  }

  void _route() {
    NetworkInfo.checkConnectivity(context);
    Provider.of<SplashController>(context, listen: false).initConfig(context,
            (ConfigModel? configModel) {
          Provider.of<SplashController>(Get.context!, listen: false)
              .initSharedPrefData();
          // Timer(const Duration(seconds: 2), () {
          final config = Provider.of<SplashController>(Get.context!, listen: false)
              .configModel;

          Future.delayed(const Duration(milliseconds: 0)).then((_) async {
            if (_updateIsRequired(config?.userAppVersionControl)) {
              RouterHelper.getUpdateRoute(action: RouteAction.pushReplacement);
            } else if (config?.maintenanceModeData?.maintenanceStatus == 1 &&
                config?.maintenanceModeData?.selectedMaintenanceSystem
                    ?.customerApp ==
                    1 &&
                !Provider.of<SplashController>(Get.context!, listen: false)
                    .isConfigCall) {
              RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
            } else if (Provider.of<AuthController>(Get.context!, listen: false)
                .isLoggedIn()) {
              Provider.of<AuthController>(Get.context!, listen: false)
                  .updateToken(Get.context!);
              if (widget.body != null) {
                // A PUSH THAT STARTED THE APP opens in the storefront it names, the same as one tapped while the app was running: the
                // screen below is read under that market's headers, currency and caches. A push that names no storefront -- which is
                // every push the backend sends today -- does not suspend here at all, so the routing below is reached in the same turn
                // of the event loop it always was.
                //
                // THIS BRANCH IS NOT REACHED TODAY and that is said here rather than left to be found: `widget.body` is always null,
                // because main.dart reads the initial message into MyApp(body:) and NOTHING READS IT AGAIN, and all three constructions
                // of SplashScreen (route_healper.dart 1055 and 1172, and line 380 of this file) pass no body. So a cold-start push is
                // routed nowhere at all -- a gap this feature did not make and does not close, recorded against J-11.3 in the tracker.
                // The settle is here so that the day the body is wired through, a push about another market does not open its order under
                // the market the app happened to resolve at launch.
                //
                // Making this callback `async` for the await does move where a throw from the routing below surfaces: an async function
                // completes its future with the error instead of throwing into initConfig, which does not wrap the call. So a bad push
                // payload -- an order id that is null, a product id that will not parse -- no longer stops initConfig half way through
                // the theme and the operational topics; it is reported as an unhandled async error instead. That is the better of the
                // two, and it is said out loud rather than left to be discovered.
                final Future<void>? movingStorefront =
                    PushStorefrontTarget.enter(widget.body!, Get.context);
                if (movingStorefront != null) {
                  await movingStorefront;
                }
                if (widget.body!.type == 'order') {
                  RouterHelper.getOrderDetailsScreenRoute(
                    action: RouteAction.pushReplacement,
                    orderId: widget.body!.orderId!,
                  );
                } else if (widget.body!.type == 'notification') {
                  RouterHelper.getNotificationRoute(
                      action: RouteAction.pushReplacement);
                } else if (widget.body!.type == 'wallet') {
                  RouterHelper.getWalletRoute(
                      action: RouteAction.pushReplacement, isBackButtonExist: true);
                } else if (widget.body!.type == 'chatting') {
                  RouterHelper.getInboxScreenRoute(
                    action: RouteAction.pushReplacement,
                    isBackButtonExist: true,
                    fromNotification: true,
                    initIndex:
                    widget.body!.messageKey == 'message_from_delivery_man'
                        ? 0
                        : 1,
                  );
                } else if (widget.body!.type == 'product_restock_update') {
                  RouterHelper.getProductDetailsRoute(
                      action: RouteAction.pushReplacement,
                      productId: int.parse(widget.body!.productId!),
                      slug: widget.body!.slug,
                      isNotification: true);
                } else {
                  RouterHelper.getNotificationRoute(
                      action: RouteAction.pushReplacement, fromNotification: true);
                }
              } else {
                // Navigator.of(Get.context!).pushReplacement(
                //   PageRouteBuilder(
                //     pageBuilder: (context, animation, secondaryAnimation) => const DashBoardScreen(),
                //     transitionDuration: Duration.zero, // Removes transition duration
                //     reverseTransitionDuration: Duration.zero, // Removes reverse transition
                //     transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
                //   ),
                // );

                RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
              }
            } else if (Provider.of<SplashController>(Get.context!, listen: false)
                .showIntro()!) {
              RouterHelper.getOnboardingRoute(
                action: RouteAction.pushReplacement,
                indicatorColor:
                Provider.of<ThemeController>(Get.context!, listen: false)
                    .darkTheme
                    ? Theme.of(Get.context!).colorScheme.onTertiary
                    : Theme.of(Get.context!).hintColor,
                selectedIndicatorColor: Theme.of(Get.context!).primaryColor,
              );
            } else {
              if (Provider.of<AuthController>(Get.context!, listen: false)
                  .getGuestToken() !=
                  null &&
                  Provider.of<AuthController>(Get.context!, listen: false)
                      .getGuestToken() !=
                      '1') {
                // Navigator.of(Get.context!).pushReplacement(
                //   PageRouteBuilder(
                //     pageBuilder: (context, animation, secondaryAnimation) => const DashBoardScreen(),
                //     transitionDuration: Duration.zero, // Removes transition duration
                //     reverseTransitionDuration: Duration.zero, // Removes reverse transition
                //     transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
                //   ),
                // );

                RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
              } else {
                Provider.of<AuthController>(Get.context!, listen: false)
                    .getGuestIdUrl();
                RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);

                // Navigator.of(Get.context!).pushReplacement(
                //   PageRouteBuilder(
                //     pageBuilder: (context, animation, secondaryAnimation) => const DashBoardScreen(),
                //     transitionDuration: Duration.zero, // Removes transition duration
                //     reverseTransitionDuration: Duration.zero, // Removes reverse transition
                //     transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
                //   ),
                // );
              }
            }
          });
          //  });
        }, (ConfigModel? configModel) async {
          Provider.of<SplashController>(Get.context!, listen: false)
              .initSharedPrefData();
          // Timer(const Duration(seconds: 1), () {
          final config = Provider.of<SplashController>(Get.context!, listen: false)
              .configModel;
          if (_updateIsRequired(config?.userAppVersionControl)) {
            RouterHelper.getUpdateRoute(action: RouteAction.pushReplacement);
          } else if (config?.maintenanceModeData?.maintenanceStatus == 1 &&
              config?.maintenanceModeData?.selectedMaintenanceSystem?.customerApp ==
                  1 &&
              !config!.localMaintenanceMode!) {
            RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
          } else if (Provider.of<AuthController>(Get.context!, listen: false)
              .isLoggedIn() &&
              !configModel!.hasLocaldb!) {
            Provider.of<AuthController>(Get.context!, listen: false)
                .updateToken(Get.context!);
            if (widget.body != null) {
              // A PUSH THAT STARTED THE APP opens in the storefront it names, the same as one tapped while the app was running: the
              // screen below is read under that market's headers, currency and caches. A push that names no storefront -- which is
              // every push the backend sends today -- does not suspend here at all, so the routing below is reached in the same turn
              // of the event loop it always was. Making this callback `async` moves where a throw from the routing below surfaces, the
              // same way as in the branch above: into this future rather than into initConfig, which does not wrap the call. And as in
              // the branch above, this one is not reached today -- nothing supplies `widget.body`.
              final Future<void>? movingStorefront =
                  PushStorefrontTarget.enter(widget.body!, Get.context);
              if (movingStorefront != null) {
                await movingStorefront;
              }
              if (widget.body!.type == 'order') {
                RouterHelper.getOrderDetailsScreenRoute(
                  action: RouteAction.pushReplacement,
                  orderId: widget.body!.orderId!,
                );
              } else if (widget.body!.type == 'notification') {
                RouterHelper.getNotificationRoute(
                    action: RouteAction.pushReplacement);
              } else if (widget.body!.type == 'wallet') {
                RouterHelper.getWalletRoute(
                    action: RouteAction.pushReplacement, isBackButtonExist: true);
              } else if (widget.body!.type == 'chatting') {
                RouterHelper.getInboxScreenRoute(
                  action: RouteAction.push,
                  isBackButtonExist: true,
                  fromNotification: true,
                  initIndex: widget.body!.messageKey == 'message_from_delivery_man'
                      ? 0
                      : 1,
                );
              } else if (widget.body!.type == 'product_restock_update') {
                RouterHelper.getProductDetailsRoute(
                    action: RouteAction.push,
                    productId: int.parse(widget.body!.productId!),
                    slug: widget.body!.slug,
                    isNotification: true);
              } else {
                RouterHelper.getNotificationRoute(
                    action: RouteAction.pushReplacement, fromNotification: true);
              }
            } else {
              RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
            }
          } else if (Provider.of<SplashController>(Get.context!, listen: false)
              .showIntro()! &&
              !configModel!.hasLocaldb!) {
            RouterHelper.getOnboardingRoute(
              action: RouteAction.pushReplacement,
              indicatorColor:
              Provider.of<ThemeController>(Get.context!, listen: false)
                  .darkTheme
                  ? Theme.of(Get.context!).colorScheme.onTertiary
                  : Theme.of(Get.context!).hintColor,
              selectedIndicatorColor: Theme.of(Get.context!).primaryColor,
            );
          } else if (!configModel!.hasLocaldb! ||
              (configModel.hasLocaldb! &&
                  configModel.localMaintenanceMode! &&
                  !(config?.maintenanceModeData?.maintenanceStatus == 1 &&
                      config?.maintenanceModeData?.selectedMaintenanceSystem
                          ?.customerApp ==
                          1))) {
            if (Provider.of<AuthController>(Get.context!, listen: false)
                .getGuestToken() !=
                null &&
                Provider.of<AuthController>(Get.context!, listen: false)
                    .getGuestToken() !=
                    '1') {
              RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
            } else {
              Provider.of<AuthController>(Get.context!, listen: false)
                  .getGuestIdUrl();
              RouterHelper.getDashboardRoute(
                  action: RouteAction.pushNamedAndRemoveUntil);
            }
          }
          // });
        }).then((bool isSuccess) {
      if (isSuccess) {
        _refreshStorefronts();
      }
    });
  }

  /// Once the shop's config has loaded, asks the server which storefronts it lists and which may sell yet, and moves a customer whose
  /// storefront was dropped to the default one. Nothing is asked while storefronts are off.
  void _refreshStorefronts() {
    final BuildContext? appContext = Get.context;
    if (!StorefrontConfig.enabled || appContext == null) {
      return;
    }

    unawaited(Provider.of<StorefrontSwitcher>(appContext, listen: false)
        .followTheServersList());
  }

  /// Whether this build is too old to run, per the shop's own setting (see [UpdateGate.isRequired], which holds the rule and its tests).
  bool _updateIsRequired(UserAppVersionControl? control) =>
      UpdateGate.isRequired(
        control: control,
        isIos: Platform.isIOS,
        installedVersion: AppConstants.appVersion,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _globalKey,
      backgroundColor: const Color(0xFF063523),
      body: Provider.of<SplashController>(context).hasConnection
      // The opening is drawn by the overlay above this route; the route
      // itself only holds the brand colour behind it.
          ? const SplashWidget()
          : Builder(builder: (context) {
        // Nothing to open into: the sequence steps aside for the message.
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _removeLaunchOverlay());
        return const NoInternetOrDataScreenWidget(
            isNoInternet: true, child: SplashScreen());
      }),
    );
  }
}

/// The launch surface — the approved Concept 3A sequence.
///
/// It is shown both while the shop's config is still loading and while the
/// splash screen decides where to send the shopper; the sequence holds its
/// resting frame until the app is ready and then hands over to Home itself, so
/// there is one opening rather than a splash followed by a second animation.
class SplashWidget extends StatelessWidget {
  const SplashWidget({super.key});

  @override
  Widget build(BuildContext context) {
    // A branded surface: the device's dark-mode choice does not apply here.
    // The animated layer lives in the root overlay, so it can outlive this
    // route and finish over the screen that replaces it.
    if (WornLook.look != null) return const LavkooLaunch();
    return const ColoredBox(color: Color(0xFF063523));
  }
}
