import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/page/part_that_failed.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/services/meta_tracking_service.dart';

import 'firebase_options.dart';

import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/local/kept_answers.dart';
import 'package:syriapharmacy/data/services/app_health_reporter.dart';
import 'package:syriapharmacy/features/health/domain/models/news_model.dart';
import 'package:syriapharmacy/features/auth/controllers/facebook_login_controller.dart';
import 'package:syriapharmacy/features/auth/controllers/google_login_controller.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/contact_us/controllers/contact_us_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/featured_deal_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/deep_link/launch_link.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/onboarding/controllers/onboarding_controller.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/reorder/controllers/re_order_controller.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/theme_preview.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/helper/app_start.dart';
import 'package:syriapharmacy/helper/store_log.dart';
import 'package:syriapharmacy/helper/firebase_start.dart';
import 'package:syriapharmacy/helper/private_files.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/localization/names_of_the_months.dart';
import 'package:syriapharmacy/push_notification/launch_push.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/repositories/address_places_repository.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/push_notification/notification_helper.dart';
import 'package:syriapharmacy/theme/controllers/experience_controller.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';
import 'package:syriapharmacy/theme/experience/theme_reveal.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'di_container.dart' as di;
import 'helper/custom_delegate.dart';
import 'localization/app_localization.dart';
import 'package:syriapharmacy/features/parcels/parcels_repository.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:syriapharmacy/theme/experience/phone_strength.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

final database = AppDatabase();

Future<void> main() async {
  writeNothingInAStoreBuild();

  // A widget that throws while BUILDING shows Flutter's grey box to shoppers in release mode.
  // A small quiet pane with a way to try again stands there instead, and it is the only mechanism
  // that truly isolates server-driven theme sections, because their descendants build after any
  // scoped override has been restored. Debug builds keep the red screen so developers still see
  // every error.
  if (kReleaseMode) {
    ErrorWidget.builder = (details) => const PartThatFailed();
  }

  // No HttpOverrides is installed here on purpose. Accepting any server certificate -- which is what a
  // `badCertificateCallback` returning true does, for every host, on every connection -- hands a shopper's
  // session, address and payment traffic to anyone able to answer for the server on the network, and it
  // cannot be told apart from the real thing by the app. `test/https_certificates_are_verified_test.dart`
  // refuses its return.
  WidgetsFlutterBinding.ensureInitialized();

  // Installed before anything else can fail: a crash during startup is exactly the one the
  // Monitoring panel never hears about otherwise.
  AppHealthReporter.install();

  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const ['Montserrat'],
        await rootBundle.loadString('assets/fonts/Montserrat/OFL.txt'));
  });

  // Only what the first page is drawn from, and all of it at once. Everything else goes on beside the page.
  final NotificationBody? body = await AppStart.untilTheFirstPage(
    files: _openTheFiles,
    services: di.init,
    push: () async {
      await _openFirebase();
      return LaunchPush.read(flutterLocalNotificationsPlugin);
    },
    link: initDynamicLinks,
  );

  GoRouter.optionURLReflectsImperativeAPIs = true;

  PhoneStrength.instance.remember(di.sl<SharedPreferences>());
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => NewsProvider()),
        ChangeNotifierProvider(
          create: (context) => di.sl<CategoryController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<ShopController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<FlashDealController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<FeaturedDealController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<BrandController>()),
        ChangeNotifierProvider(create: (context) => di.sl<ProductController>()),
        ChangeNotifierProvider(create: (context) => di.sl<BannerController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<ProductDetailsController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<OnBoardingController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<AuthController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<SearchProductController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<CouponController>()),
        ChangeNotifierProvider(create: (context) => di.sl<ChatController>()),
        ChangeNotifierProvider(create: (context) => di.sl<OrderController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<NotificationController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<ProfileController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<WishListController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<SplashController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<DynamicThemeController>(),
        ),
        // Not a ChangeNotifier: the registry never changes after startup. Provided so a renderer
        // can be reached from the widget tree instead of the service locator, which is what keeps
        // the renderers testable with a registry built for the test.
        Provider<SectionRendererRegistry>(
          create: (context) => di.sl<SectionRendererRegistry>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<CartController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<SupportTicketController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<LocalizationController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<ThemeController>()),
        ChangeNotifierProvider<ExperienceController>(
          create: (context) => di.sl<ExperienceController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<GoogleSignInController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<FacebookLoginController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<AddressController>()),
        Provider<AddressPlacesSource>(
            create: (context) => di.sl<AddressPlacesSource>()),
        ChangeNotifierProvider(create: (context) => di.sl<WalletController>()),
        ChangeNotifierProvider(create: (context) => di.sl<CompareController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<CheckoutController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<LoyaltyPointController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<LocationController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<ContactUsController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<ShippingController>(),
        ),
        ChangeNotifierProvider(
          create: (context) => di.sl<OrderDetailsController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<RefundController>()),
        ChangeNotifierProvider(create: (context) => di.sl<ReOrderController>()),
        ChangeNotifierProvider(create: (context) => di.sl<ReviewController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<SellerProductController>(),
        ),
        ChangeNotifierProvider(create: (context) => di.sl<RestockController>()),
        ChangeNotifierProvider(
          create: (context) => di.sl<StorefrontController>(),
        ),
        Provider<ParcelsRepository>(create: (_) => di.sl<ParcelsRepository>()),
        // For what a page holds itself of the storefront the customer is on.
        Provider<StorefrontChangeNotifier>(
          create: (context) => di.sl<StorefrontChangeNotifier>(),
        ),
        // What the storefront chooser does with a choice: it uses the controller above, so the screens that listen to it hear the choice.
        Provider<StorefrontSwitcher>(
          create: (context) {
            // The localisation controller of the TREE, not the locator's: `setLanguage` reaches into the tree for the auth and theme
            // controllers, so the instance the screens are built on is the only one that can do it. Resolved once here rather than in
            // the callbacks, which outlive this build.
            final LocalizationController localization =
                Provider.of<LocalizationController>(context, listen: false);

            return StorefrontSwitcher(
              storefrontController: Provider.of<StorefrontController>(
                context,
                listen: false,
              ),
              applyHeaders: () => di.sl<DioClient>().updateHeader(null, null),
              changeNotifier: di.sl<StorefrontChangeNotifier>(),
              // I1-16: a market that does not present the language the customer is reading moves them to one it does. Dormant until a
              // server answers per-market languages, and the switcher refuses any language this build ships no strings for.
              theLanguageTheyAreReading: () => localization.locale.languageCode,
              moveTheLanguageTo: localization.setLanguage,
            );
          },
        ),
      ],
      child: MyApp(body: body),
    ),
  );

  AppStart.besideTheFirstPage(<FutureOr<void> Function()>[
    () => SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    () async {
      await _openFirebase();
      await NotificationHelper.initialize(flutterLocalNotificationsPlugin);
    },
    () async {
      await _openFirebase();
      await NotificationHelper.showWhileOpen();
    },
    () => MetaTrackingService().initialize(
        dioClient: di.sl<DioClient>(), settings: di.sl<SharedPreferences>()),
    // What earlier versions kept among the settings, and what has grown too old or too much since.
    () => KeptAmongTheSettings(di.sl<SharedPreferences>()).forgetAll(),
    () => KeptInTheDatabase(database).tidy(now: DateTime.now()),
    () async {
      if (defaultTargetPlatform != TargetPlatform.android) return;
      final phone = await DeviceInfoPlugin().androidInfo;
      PhoneStrength.instance.hasMemory(phone.physicalRamSize);
    },
    // This launch, plus any crash the previous one left behind.
    () => AppHealthReporter.reportLaunch(di.sl<DioClient>()),
    () async {
      if (!FlutterDownloader.initialized) {
        await FlutterDownloader.initialize(debug: kDebugMode, ignoreSsl: false);
      }
    },
  ]);
}

Future<void> _openTheFiles() async {
  await Hive.initFlutter();
  Hive.init((await PrivateFiles.directory()).path);
}

Future<void>? _firebase;

Future<void> _openFirebase() => _firebase ??= _startFirebase();

Future<void> _startFirebase() async {
  if (Firebase.apps.isEmpty) {
    await startFirebase(() => Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform));
  }
  FirebaseMessaging.onBackgroundMessage(myBackgroundMessageHandler);
}

/// Keeps the link the app was opened by for the start screen, which opens it when nothing stands before it.
///
/// Both platforms have `flutter_deeplinking_enabled`, so the engine hands the link to the router as well, where it is held the same way
/// until the start is over ([RouterHelper.goRoutes]).
Future<void> initDynamicLinks() async {
  final Uri? link = await AppLinks().getInitialLink();
  if (link == null) return;

  // A merchant's theme preview link carries its token in the query (`?theme_preview=…`). It is taken before the first theme request is
  // made, so the home page the app asks for on this launch is the draft the merchant opened (J-V1). A build that accepts no preview token
  // holds nothing, and a link without one changes nothing.
  ThemePreview.show(ThemePreview.tokenIn(link));
  LaunchLink.hold(link);
}

class MyApp extends StatefulWidget {
  /// The push that started the app.
  final NotificationBody? body;

  /// The link that started the app, where the phone handed it over before the first page.
  final String? route;
  const MyApp({super.key, required this.body, this.route});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  LavkooLook? _wornLook;
  String? _wornLanguage;

  /// The theme of [_wornLook] in [_wornLanguage]. Made once: a new one never equals the last, and every
  /// widget that reads the theme would draw again whenever the settings of the shop are told of.
  late ThemeData _wornTheme;

  @override
  void initState() {
    // Before the start screen is built, which takes it from there.
    LaunchPush.body = widget.body;
    LaunchLink.isStarting = true;
    if (widget.route != null) LaunchLink.hold(Uri.parse(widget.route!));
    if (widget.body case final push?) LaunchPush.tellsItWasOpened(push);
    WidgetsBinding.instance.addObserver(this);
    super.initState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      HowFresh.follow(state);

  @override
  void didChangePlatformBrightness() =>
      Provider.of<ThemeController>(context, listen: false).followDevice();

  /// The theme the app wears.
  ThemeData _themeOf(
      {required Experience experience,
      required bool isDark,
      required String languageCode}) {
    final look =
        LavkooLook(experience, isDark ? Brightness.dark : Brightness.light);
    if (look != _wornLook || languageCode != _wornLanguage) {
      _wornLook = look;
      _wornLanguage = languageCode;
      WornLook.wear(look, languageCode: languageCode);
      _wornTheme = signatureTheme(look, languageCode: languageCode);
      SchedulerBinding.instance
          .addPostFrameCallback((_) => _drawEverythingAgain());
    }

    return _wornTheme;
  }

  /// The brand palette and the text styles are read without a context, so a widget that reads only
  /// those is not told that the look changed. Each is asked to draw again, and keeps its state.
  void _drawEverythingAgain() {
    if (!mounted) return;
    void draw(Element element) {
      element.markNeedsBuild();
      element.visitChildren(draw);
    }

    context.visitChildElements(draw);
  }

  /// Words as large as the phone asks for, up to what the screens hold, at the scale of the look.
  TextScaler _textScaler(BuildContext context) {
    final asked = MediaQuery.textScalerOf(context).scale(16) / 16;
    return TextScaler.linear(
        asked.clamp(1, 1.3) * WornLook.look.typography.scale);
  }

  @override
  Widget build(BuildContext context) {
    List<Locale> locals = [];
    for (var language in AppConstants.languages) {
      locals.add(Locale(language.languageCode!, language.countryCode));
    }

    final experience = context.watch<ExperienceController>().experience;
    final isDark = context
        .select<ThemeController, bool>((controller) => controller.darkTheme);

    return Consumer<LocalizationController>(
      builder: (context, localizationController, _) {
        final theme = _themeOf(
          experience: experience,
          isDark: isDark,
          languageCode: localizationController.locale.languageCode,
        );

        return MaterialApp.router(
          routerConfig: RouterHelper.goRoutes,
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: theme,
          // The reveal is the movement; beneath it the colours change at once.
          themeAnimationDuration: Duration.zero,
          locale: localizationController.locale,
          localizationsDelegates: [
            AppLocalization.delegate,
            NamesOfTheMonths.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            FallbackLocalizationDelegate(),
          ],
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: _textScaler(context)),
              child: ThemeReveal(
                child: LavkooSafeGround(child: child!),
              ),
            );
          },
          supportedLocales: locals,
        );
      },
    );
  }
}

class Get {
  static BuildContext? get context => navigatorKey.currentContext;
  static NavigatorState? get navigator => navigatorKey.currentState;
}
