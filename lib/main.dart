// assets/lottie copy/empty.json assets/lottie copy/fire.json assets/lottie copy/getnotification.json assets/lottie copy/succes.json assets/lottie copy/Whatsapp.json
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'package:syriapharmacy/features/splash/screens/splash_screen.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/helper/store_log.dart';
import 'package:syriapharmacy/helper/firebase_start.dart';
import 'package:syriapharmacy/helper/private_files.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/localization/names_of_the_months.dart';
import 'package:syriapharmacy/push_notification/launch_push.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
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
import 'features/splash/domain/models/config_model.dart';
import 'helper/custom_delegate.dart';
import 'localization/app_localization.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

final database = AppDatabase();

Future<void> main() async {
  writeNothingInAStoreBuild();

  // A widget that throws while BUILDING shows Flutter's grey box to shoppers in release mode.
  // Collapsing it to nothing is strictly better on a shop screen — a missing card beats a grey
  // rectangle — and it is the only mechanism that truly isolates server-driven theme sections,
  // because their descendants build after any scoped override has been restored. Debug builds
  // keep the red screen so developers still see every error.
  if (kReleaseMode) {
    ErrorWidget.builder = (details) => const SizedBox.shrink();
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

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Hive.initFlutter();
  Hive.init((await PrivateFiles.directory()).path);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const ['Montserrat'],
        await rootBundle.loadString('assets/fonts/Montserrat/OFL.txt'));
  });

  if (Firebase.apps.isEmpty) {
    await startFirebase(() => Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform));
  }

  if (!FlutterDownloader.initialized) {
    await FlutterDownloader.initialize(debug: kDebugMode, ignoreSsl: false);
  }
  await di.init();
  // Initialize Meta Tracking Service
  MetaTrackingService().initialize(
      dioClient: di.sl<DioClient>(), settings: di.sl<SharedPreferences>());

  // Fire-and-forget: this launch, plus any crash the previous one left behind. Never awaited —
  // the app must not wait on a monitoring counter to start.
  unawaited(AppHealthReporter.reportLaunch(di.sl<DioClient>()));

  flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
  String? path;
  final NotificationBody? body =
      await LaunchPush.read(flutterLocalNotificationsPlugin);

  try {
    await NotificationHelper.initialize(flutterLocalNotificationsPlugin);
    FirebaseMessaging.onBackgroundMessage(myBackgroundMessageHandler);
    path = await initDynamicLinks();
  } catch (_) {}

  GoRouter.optionURLReflectsImperativeAPIs = true;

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
              theLanguageTheyAreReading: () =>
                  localization.locale.languageCode,
              moveTheLanguageTo: localization.setLanguage,
            );
          },
        ),
      ],
      child: MyApp(body: body, route: path),
    ),
  );
}

/// The path the app was opened on, when it was opened by a link.
///
/// Navigation itself is not done here. Both platforms have `flutter_deeplinking_enabled`, so the
/// engine hands the link to the router and `RouterHelper` matches it — a published path lands on
/// the gateway, which asks the shop what the link means. Routing it a second time from this stream
/// would open the screen twice. What is still needed here is the answer to "did a link start this
/// launch", because the app has to finish loading its config before that screen can be built.
Future<String?> initDynamicLinks() async {
  final uri = await AppLinks().getInitialLink();

  // A merchant's theme preview link carries its token in the QUERY (`?theme_preview=…`), and only
  // the PATH leaves this function, because navigation is the router's. The token is taken here,
  // where the whole link is still in hand and before the first theme request is made, so the home
  // page the app asks for on this launch is the draft the merchant opened (J-V1). A build that
  // accepts no preview token holds nothing, and a link without one changes nothing.
  if (uri != null) ThemePreview.show(ThemePreview.tokenIn(uri));

  return uri?.path;
}

class MyApp extends StatefulWidget {
  /// The push that started the app.
  final NotificationBody? body;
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
    if (widget.body case final push?) LaunchPush.tellsItWasOpened(push);
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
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

  void _loadData() async {
    if (widget.route != null) {
      final AuthController authProvider = Provider.of<AuthController>(
        context,
        listen: false,
      );

      if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
        await Provider.of<ProfileController>(
          context,
          listen: false,
        ).getUserInfo(context);
      }

      if (mounted) {
        Provider.of<SplashController>(context, listen: false).initConfig(
          context,
          (_) {},
          (ConfigModel? configModel) async {
            if (configModel != null) {
              // A launch from a link loads the config here and may never reach the splash screen, which asks at its own start.
              if (StorefrontConfig.enabled) {
                unawaited(
                  Provider.of<StorefrontSwitcher>(
                    context,
                    listen: false,
                  ).followTheServersList(),
                );
              }
              if (authProvider.isLoggedIn()) {
                await authProvider.updateToken(context);
              }
            }
          },
        );
      }
    }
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

    return Consumer<SplashController>(
      builder: (context, splashController, _) {
        if ((widget.route != null && splashController.configModel == null)) {
          return Theme(
            data: _themeOf(
              experience: experience,
              isDark: isDark,
              languageCode: Provider.of<LocalizationController>(
                context,
                listen: false,
              ).locale.languageCode,
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData.fromView(View.of(context)),
                child: SplashWidget(),
              ),
            ),
          );
        }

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
      },
    );
  }
}

class Get {
  static BuildContext? get context => navigatorKey.currentContext;
  static NavigatorState? get navigator => navigatorKey.currentState;
}
