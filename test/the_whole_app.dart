import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/featured_deal_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/main.dart' show database, navigatorKey;
import 'package:syriapharmacy/theme/controllers/experience_controller.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

/// The shop as the network shows it. [answers] says what it has at a path that ends so, whole where it is an answer
/// of its own; everything else is an empty list.
class AShopOnTheNetwork implements HttpClientAdapter {
  /// Counts every question and every answer, so that a test can tell when nothing moves any more.
  static int moves = 0;

  final Map<String, Object? Function(RequestOptions asked)> answers = {
    for (final String path in const <String>[
      'chat/list/delivery-man',
      'chat/list/seller',
      'restock-requests/list',
      'customer/order/list',
    ])
      path: (_) => <String, Object>{
            ...aPageOf(const <Object>[]),
            'limit': '10',
            'offset': '1',
          },
    for (final String path in const <String>[
      'notifications',
      'brands',
      'products/latest',
      'products/featured',
      'products/discounted-product',
      'products/just-for-you',
      'products/most-searching',
      'products/clearance-sale',
      'seller/list/top',
      'seller/list/all',
    ])
      path: (_) => aPageOf(const <Object>[]),
    'customer/info': (_) => const <String, Object>{'id': 1},
  };

  /// A part of a list, under every name the shop gives one.
  static Map<String, Object> aPageOf(List<Object> rows,
          {int offset = 1, int? of}) =>
      <String, Object>{
        'total_size': of ?? rows.length,
        'limit': 10,
        'offset': offset,
        for (final String name in const <String>[
          'products',
          'brands',
          'sellers',
          'orders',
          'chat',
          'notification',
          'data',
        ])
          name: rows,
      };

  final List<RequestOptions> asked = <RequestOptions>[];

  /// A phone with no network while true.
  bool isOutOfReach = false;

  /// Everything asked waits for this one while it is set.
  Completer<void>? hold;

  Iterable<RequestOptions> askedAt(String path) =>
      asked.where((RequestOptions one) => one.uri.path.endsWith(path));

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    moves++;
    final Object? answer = answers.entries
        .where((entry) => options.uri.path.endsWith(entry.key))
        .lastOrNull
        ?.value(options);
    await hold?.future;
    moves++;
    if (isOutOfReach) {
      throw DioException.connectionError(
          requestOptions: options, reason: 'no network');
    }

    if (answer is ResponseBody) return answer;

    return ResponseBody.fromString(jsonEncode(answer ?? const <Object>[]), 200,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>[Headers.jsonContentType],
        });
  }

  @override
  void close({bool force = false}) {}
}

/// Config that is held already and not asked for.
class _Splash extends SplashWithConfig {
  _Splash(super.config);

  @override
  Future<bool> initConfig(BuildContext context, Function(ConfigModel?)? onLocal,
          Function(ConfigModel?)? onRemote,
          {bool notify = true}) async =>
      true;

  @override
  Future<void> getBusinessPagesList(String type) async {}
}

/// The app as `di_container.dart` puts it together: its own controllers, services, repositories and client. Of a test are the network, the
/// settings, and a phone without plug-ins.
class TheWholeApp {
  TheWholeApp._(this.shop, this.settings, this.config);

  /// One for all tests of a file, because the app opens the database in it once.
  static final Directory _files = Directory.systemTemp.createTempSync('app');

  final AShopOnTheNetwork shop;
  final SharedPreferences settings;
  final ConfigModel config;

  static Future<TheWholeApp> of(
    WidgetTester tester, {
    Map<String, Object> settings = const <String, Object>{},
    ConfigModel? config,
    FlutterSecureStoragePlatform? secureStore,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.languageCode: 'en',
      AppConstants.analyticsClientId: 'client',
      ...settings,
    });
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    if (secureStore != null) {
      FlutterSecureStoragePlatform.instance = secureStore;
    }
    final TestDefaultBinaryMessenger phone =
        tester.binding.defaultBinaryMessenger;
    const MethodChannel paths =
        MethodChannel('plugins.flutter.io/path_provider');
    phone.setMockMethodCallHandler(paths, (_) async => _files.path);
    phone.setMockStreamHandler(
        const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
        MockStreamHandler.inline(
            onListen: (_, MockStreamHandlerEventSink events) =>
                events.success(<String>['wifi'])));
    addTearDown(() {
      phone.setMockMethodCallHandler(paths, null);
    });

    await tester.runAsync(() => database.deleteCacheResponsesByPrefix(''));
    await di.sl.reset();
    await tester.runAsync(di.init);
    addTearDown(di.sl.reset);
    final AShopOnTheNetwork shop = AShopOnTheNetwork();
    di.sl<DioClient>().dio!.httpClientAdapter = shop;
    DioClient.clearMemoryCache();

    return TheWholeApp._(
        shop, await SharedPreferences.getInstance(), config ?? shopConfig());
  }

  /// The controller the pages are built on.
  T held<T extends Object>() =>
      Provider.of<T>(navigatorKey.currentContext!, listen: false);

  static ChangeNotifierProvider<T> _of<T extends ChangeNotifier>() =>
      ChangeNotifierProvider<T>(create: (_) => di.sl<T>());

  List<SingleChildWidget> get providers => <SingleChildWidget>[
        ChangeNotifierProvider<SplashController>(
            create: (_) => _Splash(config)),
        _of<CategoryController>(),
        _of<ShopController>(),
        _of<FlashDealController>(),
        _of<FeaturedDealController>(),
        _of<BrandController>(),
        _of<ProductController>(),
        _of<BannerController>(),
        _of<ProductDetailsController>(),
        _of<AuthController>(),
        _of<SearchProductController>(),
        _of<CouponController>(),
        _of<ChatController>(),
        _of<OrderController>(),
        _of<NotificationController>(),
        _of<ProfileController>(),
        _of<WishListController>(),
        _of<DynamicThemeController>(),
        Provider<SectionRendererRegistry>(
            create: (_) => di.sl<SectionRendererRegistry>()),
        _of<CartController>(),
        _of<SupportTicketController>(),
        _of<LocalizationController>(),
        _of<ThemeController>(),
        _of<ExperienceController>(),
        _of<AddressController>(),
        _of<WalletController>(),
        _of<CompareController>(),
        _of<CheckoutController>(),
        _of<LoyaltyPointController>(),
        _of<ShippingController>(),
        _of<OrderDetailsController>(),
        _of<SellerProductController>(),
        _of<RestockController>(),
      ];

  /// The network and the files answer outside the clock of a test. After its turns it waits, with that clock standing still, until nothing was
  /// asked or answered for a while: on a busy machine the answers come later than the turns are over. The store on the phone works beside the app
  /// and one question after the other, so its answer to a question of the test says that it has answered all that was asked before.
  /// A pump of no time at all still runs the timers of no length, which the next question may hang on; a pump without a time runs none.
  static Future<void> letItRun(WidgetTester tester, {int turns = 10}) async {
    Future<void> aMoment() => tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    for (int turn = 0; turn < turns; turn++) {
      await aMoment();
      await tester.pump(const Duration(milliseconds: 60));
    }
    for (int quiet = 0, wait = 0; quiet < 12 && wait < 200; wait++) {
      final int before = AShopOnTheNetwork.moves;
      await tester.runAsync(() => database.customSelect('SELECT 1').get());
      await aMoment();
      await tester.pump(Duration.zero);
      quiet = before == AShopOnTheNetwork.moves ? quiet + 1 : 0;
    }
  }

  /// Until nothing more is asked for, however busy the machine is: a test that ends while a list is on its way leaves its answer to
  /// controllers that are gone.
  Future<void> letItFinish(WidgetTester tester) async {
    for (int quiet = 0, asked = -1; quiet < 3;) {
      quiet = asked == shop.asked.length ? quiet + 1 : 0;
      asked = shop.asked.length;
      await letItRun(tester);
    }
  }
}
