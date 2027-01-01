import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:syriapharmacy/data/datasource/local/session_secrets.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/reposotories/data_sync_repo.dart';
import 'package:syriapharmacy/data/reposotories/data_sync_repo_interface.dart';
import 'package:syriapharmacy/data/services/data_sync_service.dart';
import 'package:syriapharmacy/data/services/deep_link_resolver.dart';
import 'package:syriapharmacy/data/services/data_sync_service_interface.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/address/domain/repositories/address_repository_interface.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/auth/controllers/facebook_login_controller.dart';
import 'package:syriapharmacy/features/auth/controllers/google_login_controller.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/banner/domain/repositories/banner_repository.dart';
import 'package:syriapharmacy/features/banner/domain/repositories/banner_repository_interface.dart';
import 'package:syriapharmacy/features/banner/domain/services/banner_service.dart';
import 'package:syriapharmacy/features/banner/domain/services/banner_service_interface.dart';
import 'package:syriapharmacy/features/brand/domain/repositories/brand_repo_interface.dart';
import 'package:syriapharmacy/features/brand/domain/repositories/brand_repository.dart';
import 'package:syriapharmacy/features/brand/domain/services/brand_service.dart';
import 'package:syriapharmacy/features/brand/domain/services/brand_service_interface.dart';
import 'package:syriapharmacy/features/cart/domain/repositories/cart_repository.dart';
import 'package:syriapharmacy/features/cart/domain/repositories/cart_repository_interface.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service_interface.dart';
import 'package:syriapharmacy/features/category/domain/repositories/category_repo.dart';
import 'package:syriapharmacy/features/category/domain/repositories/category_repo_interface.dart';
import 'package:syriapharmacy/features/category/domain/services/category_service.dart';
import 'package:syriapharmacy/features/category/domain/services/category_service_interface.dart';
import 'package:syriapharmacy/features/chat/domain/repositories/chat_repository.dart';
import 'package:syriapharmacy/features/chat/domain/repositories/chat_repository_interface.dart';
import 'package:syriapharmacy/features/chat/domain/services/chat_service.dart';
import 'package:syriapharmacy/features/chat/domain/services/chat_service_interface.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository_interface.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/compare/domain/repositories/compare_repository.dart';
import 'package:syriapharmacy/features/compare/domain/repositories/compare_repository_interface.dart';
import 'package:syriapharmacy/features/compare/domain/services/compare_service.dart';
import 'package:syriapharmacy/features/compare/domain/services/compare_service_interface.dart';
import 'package:syriapharmacy/features/contact_us/controllers/contact_us_controller.dart';
import 'package:syriapharmacy/features/contact_us/domain/repository/contact_us_repository.dart';
import 'package:syriapharmacy/features/contact_us/domain/repository/contact_us_repository_interface.dart';
import 'package:syriapharmacy/features/contact_us/domain/services/contact_us_service.dart';
import 'package:syriapharmacy/features/contact_us/domain/services/contact_us_service_interface.dart';
import 'package:syriapharmacy/features/coupon/domain/repositories/coupon_repository.dart';
import 'package:syriapharmacy/features/coupon/domain/repositories/coupon_repository_interface.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:syriapharmacy/features/address/domain/repositories/address_places_repository.dart';
import 'package:syriapharmacy/features/address/domain/repositories/address_repository.dart';
import 'package:syriapharmacy/features/deal/controllers/featured_deal_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/deal/domain/repositories/featured_deal_repository.dart';
import 'package:syriapharmacy/features/deal/domain/repositories/featured_deal_repository_interface.dart';
import 'package:syriapharmacy/features/deal/domain/repositories/flash_deal_repository.dart';
import 'package:syriapharmacy/features/deal/domain/repositories/flash_deal_repository_interface.dart';
import 'package:syriapharmacy/features/deal/domain/services/featured_deal_service.dart';
import 'package:syriapharmacy/features/deal/domain/services/featured_deal_service_interface.dart';
import 'package:syriapharmacy/features/deal/domain/services/flash_deal_service.dart';
import 'package:syriapharmacy/features/deal/domain/services/flash_deal_service_interface.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/location/domain/repositories/location_repository.dart';
import 'package:syriapharmacy/features/location/domain/repositories/location_repository_interface.dart';
import 'package:syriapharmacy/features/location/domain/services/location_service.dart';
import 'package:syriapharmacy/features/location/domain/services/location_service_interface.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/repositories/loyalty_point_repository_interface.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/services/loyalty_poin_service.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/services/loyalty_point_service_interface.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/notification/domain/repositories/notification_repository.dart';
import 'package:syriapharmacy/features/notification/domain/repositories/notification_repository_interface.dart';
import 'package:syriapharmacy/features/notification/domain/services/notification_service.dart';
import 'package:syriapharmacy/features/notification/domain/services/notification_service_interface.dart';
import 'package:syriapharmacy/features/onboarding/controllers/onboarding_controller.dart';
import 'package:syriapharmacy/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:syriapharmacy/features/onboarding/domain/repositories/onboarding_repository_interface.dart';
import 'package:syriapharmacy/features/onboarding/domain/services/onboarding_service.dart';
import 'package:syriapharmacy/features/onboarding/domain/services/onboarding_service_interface.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order/domain/repositories/order_repository.dart';
import 'package:syriapharmacy/features/order/domain/repositories/order_repository_interface.dart';
import 'package:syriapharmacy/features/order/domain/services/order_service.dart';
import 'package:syriapharmacy/features/order/domain/services/order_service_interface.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/repositories/order_details_repository.dart';
import 'package:syriapharmacy/features/order_details/domain/repositories/order_details_repository_interface.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product/domain/repositories/product_repository.dart';
import 'package:syriapharmacy/features/product/domain/repositories/product_repository_interface.dart';
import 'package:syriapharmacy/features/product/domain/repositories/seller_product_repository.dart';
import 'package:syriapharmacy/features/product/domain/repositories/seller_product_repository_interface.dart';
import 'package:syriapharmacy/features/product/domain/services/product_service.dart';
import 'package:syriapharmacy/features/product/domain/services/product_service_interface.dart';
import 'package:syriapharmacy/features/product/domain/services/seller_product_service.dart';
import 'package:syriapharmacy/features/product/domain/services/seller_product_service_interface.dart';
import 'package:syriapharmacy/features/pay_plans/domain/repositories/pay_plans_repository.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/repositories/product_details_repository.dart';
import 'package:syriapharmacy/features/product_details/domain/repositories/product_details_repository_interface.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/repositories/profile_repository.dart';
import 'package:syriapharmacy/features/profile/domain/repositories/profile_repository_interface.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service_interface.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/domain/repositories/refund_repository.dart';
import 'package:syriapharmacy/features/refund/domain/repositories/refund_repository_interface.dart';
import 'package:syriapharmacy/features/refund/domain/services/refund_service.dart';
import 'package:syriapharmacy/features/refund/domain/services/refund_service_interface.dart';
import 'package:syriapharmacy/features/reorder/controllers/re_order_controller.dart';
import 'package:syriapharmacy/features/reorder/domain/repositories/re_order_repository.dart';
import 'package:syriapharmacy/features/reorder/domain/repositories/re_order_repository_interface.dart';
import 'package:syriapharmacy/features/reorder/domain/services/re_order_service.dart';
import 'package:syriapharmacy/features/reorder/domain/services/re_order_service_interface.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/domain/repositories/restock_repository.dart';
import 'package:syriapharmacy/features/restock/domain/repositories/restock_repository_interface.dart';
import 'package:syriapharmacy/features/restock/domain/services/restock_service.dart';
import 'package:syriapharmacy/features/restock/domain/services/restock_service_interface.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/domain/repositories/review_repository.dart';
import 'package:syriapharmacy/features/review/domain/repositories/review_repository_interface.dart';
import 'package:syriapharmacy/features/review/domain/services/review_service.dart';
import 'package:syriapharmacy/features/review/domain/services/review_service_interface.dart';
import 'package:syriapharmacy/features/search_product/domain/repositories/search_product_repository_interface.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/repositories/shipping_repository.dart';
import 'package:syriapharmacy/features/shipping/domain/repositories/shipping_repository_interface.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:syriapharmacy/features/shop/domain/repositories/shop_repository.dart';
import 'package:syriapharmacy/features/shop/domain/repositories/shop_repository_interface.dart';
import 'package:syriapharmacy/features/shop/domain/services/shop_service.dart';
import 'package:syriapharmacy/features/shop/domain/services/shop_service_interface.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/repositories/dynamic_theme_repository.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/repositories/dynamic_theme_repository_interface.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/dynamic_theme_service.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/dynamic_theme_service_interface.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/section_forms.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/splash/domain/repositories/splash_repository.dart';
import 'package:syriapharmacy/features/splash/domain/repositories/splash_repository_interface.dart';
import 'package:syriapharmacy/features/splash/domain/services/splash_service.dart';
import 'package:syriapharmacy/features/splash/domain/services/splash_service_interface.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/repositories/storefront_repository.dart';
import 'package:syriapharmacy/features/storefront/domain/repositories/storefront_repository_interface.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/stale_storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/repositories/support_ticket_repository.dart';
import 'package:syriapharmacy/features/support/domain/repositories/support_ticket_repository_interface.dart';
import 'package:syriapharmacy/features/support/domain/services/support_ticket_service.dart';
import 'package:syriapharmacy/features/support/domain/services/support_ticket_service_interface.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:syriapharmacy/features/wallet/domain/repositories/wallet_repository_interface.dart';
import 'package:syriapharmacy/features/wallet/domain/services/wallet_service.dart';
import 'package:syriapharmacy/features/wallet/domain/services/wallet_service_interface.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/features/wishlist/domain/repositories/wishlist_repository.dart';
import 'package:syriapharmacy/features/wishlist/domain/repositories/wishlist_repository_interface.dart';
import 'package:syriapharmacy/features/wishlist/domain/services/wishlist_service.dart';
import 'package:syriapharmacy/features/wishlist/domain/services/wishlist_service_interface.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/helper/network_info.dart';
import 'package:syriapharmacy/data/local/cache_response.dart'
    show KeptInTheDatabase;
import 'package:syriapharmacy/main.dart' show database;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/theme/controllers/experience_controller.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/datasource/remote/dio/logging_interceptor.dart';
import 'features/loyaltyPoint/domain/repositories/loyalty_point_repository.dart';
import 'features/search_product/domain/repositories/search_product_repository.dart';
import 'package:syriapharmacy/features/parcels/parcels_repository.dart';
import 'package:syriapharmacy/features/wholesale/domain/wholesale_repository.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Core
  final sharedPreferences = await SharedPreferences.getInstance();
  // Before the first client is built: its headers carry the token.
  await SessionSecrets.of(sharedPreferences).open();
  StorefrontConfig.openWith(sharedPreferences);
  sl.registerLazySingleton(() => sharedPreferences);
  sl.registerLazySingleton(() => Dio());
  sl.registerLazySingleton(() => LoggingInterceptor());
  sl.registerLazySingleton(() => Connectivity());
  sl.registerLazySingleton(() => NetworkInfo(sl()));
  sl.registerLazySingleton(() => DioClient(AppConstants.baseUrl, sl(),
      loggingInterceptor: sl(),
      sharedPreferences: sl(),
      kept: KeptInTheDatabase(database),
      forgetThePages: database.clearCacheResponses,
      becomeAGuest: () => sl<AuthServiceInterface>().getGuestId()));

  sl.registerLazySingleton(() => ParcelsRepository(
      dioClient: sl(),
      guestId: () => sl<AuthServiceInterface>().getGuestIdToken()));

  sl.registerLazySingleton(() => WholesaleRepository(dioClient: sl()));

  // What a change of storefront clears and whom it tells: the controllers below join it when they are built.
  sl.registerLazySingleton(() => StorefrontChangeNotifier(
        clearHttpCache: sl<DioClient>().clearStorefrontCache,
        clearLocalCache: database.deleteCacheResponsesOfStorefront,
        isSignedIn: () => sl<AuthServiceInterface>().isLoggedIn(),
      ));

  // Which marketing topics this device is on. It is one of the notifier's listeners, so a customer who moves to another storefront
  // leaves the market they left and joins the one they chose; the device token registration and signing out ask it directly.
  sl.registerLazySingleton(() => StorefrontTopicSubscriber.forDevice(sl()));
  sl<StorefrontChangeNotifier>().register(sl<StorefrontTopicSubscriber>());

  DataSyncRepoInterface dataSyncRepoInterface =
      DataSyncRepo(dioClient: sl(), sharedPreferences: sl());
  sl.registerLazySingleton(() => dataSyncRepoInterface);
  DataSyncServiceInterface dataSyncServiceInterface =
      DataSyncService(dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => dataSyncServiceInterface);

  // Repository
  sl.registerLazySingleton(
      () => DataSyncRepo(dioClient: sl(), sharedPreferences: sl()));
  sl.registerLazySingleton(
      () => CategoryRepository(dioClient: sl(), dataSyncRepoInterface: sl()));
  sl.registerLazySingleton(() => FlashDealRepository(dioClient: sl()));
  sl.registerLazySingleton(() =>
      FeaturedDealRepository(dioClient: sl(), dataSyncRepoInterface: sl()));
  sl.registerLazySingleton(() => IdentityShop(dioClient: sl()));
  sl.registerLazySingleton(
      () => BrandRepository(dioClient: sl(), dataSyncRepoInterface: sl()));
  sl.registerLazySingleton(
      () => ProductRepository(dioClient: sl(), dataSyncRepoInterface: sl()));
  sl.registerLazySingleton(
      () => BannerRepository(dioClient: sl(), dataSyncRepoInterface: sl()));
  sl.registerLazySingleton(() => OnBoardingRepository(dioClient: sl()));
  sl.registerLazySingleton(
      () => AuthRepository(dioClient: sl(), sharedPreferences: sl()));
  sl.registerLazySingleton(() => ProductDetailsRepository(dioClient: sl()));
  sl.registerLazySingleton<PayPlansRepositoryInterface>(
      () => PayPlansRepository(dioClient: sl()));
  sl.registerLazySingleton(
      () => SearchProductRepository(dioClient: sl(), sharedPreferences: sl()));
  sl.registerLazySingleton(() => OrderRepository(dioClient: sl()));
  sl.registerLazySingleton(
      () => ShopRepository(dioClient: sl(), dataSyncRepoInterface: sl()));
  sl.registerLazySingleton(() => CouponRepository(dioClient: sl()));
  sl.registerLazySingleton(() => ChatRepository(dioClient: sl()));
  sl.registerLazySingleton(() => NotificationRepository(dioClient: sl()));
  sl.registerLazySingleton(
      () => ProfileRepository(dioClient: sl(), sharedPreferences: sl()));
  sl.registerLazySingleton(() => WishListRepository(dioClient: sl()));
  sl.registerLazySingleton(
      () => CartRepository(dioClient: sl(), dataSyncRepoInterface: sl()));
  sl.registerLazySingleton(
      () => SplashRepository(sharedPreferences: sl(), dioClient: sl()));
  sl.registerLazySingleton(() => DynamicThemeRepository(dioClient: sl()));
  sl.registerLazySingleton(() => SupportTicketRepository(dioClient: sl()));
  sl.registerLazySingleton(() => AddressRepository(dioClient: sl()));
  sl.registerLazySingleton<AddressPlacesSource>(
      () => AddressPlacesRepository(dioClient: sl()));
  sl.registerLazySingleton(() => WalletRepository(dioClient: sl()));
  sl.registerLazySingleton(() => CompareRepository(dioClient: sl()));
  sl.registerLazySingleton(() => LoyaltyPointRepository(dioClient: sl()));
  sl.registerLazySingleton(() => CheckoutRepository(dioClient: sl()));
  sl.registerLazySingleton(() => LocationRepository(dioClient: sl()));
  sl.registerLazySingleton(() => ShippingRepository(dioClient: sl()));
  sl.registerLazySingleton(() => ContactUsRepository(dioClient: sl()));
  sl.registerLazySingleton(() =>
      SellerProductRepository(dioClient: sl(), dataSyncRepoInterface: sl()));
  sl.registerLazySingleton(() => OrderDetailsRepository(dioClient: sl()));
  sl.registerLazySingleton(() => RefundRepository(dioClient: sl()));
  sl.registerLazySingleton(() => ReOrderRepository(dioClient: sl()));
  sl.registerLazySingleton(() => RestockRepository(dioClient: sl()));

  // Provider
  sl.registerFactory(() => CategoryController(
      categoryServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => ShopController(
      shopServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => FlashDealController(
      flashDealServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => FeaturedDealController(
      featuredDealServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => BrandController(
      brandRepo: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => ProductController(
      productServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => BannerController(
      bannerServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(
      () => OnBoardingController(onBoardingServiceInterface: sl()));
  sl.registerFactory(() => AuthController(authServiceInterface: sl()));
  sl.registerFactory(() => ProductDetailsController(
      productDetailsServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => SearchProductController(
      searchProductServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => OrderController(orderServiceInterface: sl()));
  sl.registerFactory(() => CouponController(
      couponRepo: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => ChatController(chatServiceInterface: sl()));
  sl.registerFactory(
      () => NotificationController(notificationServiceInterface: sl()));
  sl.registerFactory(() => ProfileController(
      profileServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => WishListController(
      wishlistServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => SplashController(
      splashServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerLazySingleton(() => DynamicThemeController(
      dynamicThemeServiceInterface: sl(),
      experienceController: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => CartController(
      cartServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(
      () => SupportTicketController(supportTicketServiceInterface: sl()));
  sl.registerFactory(
      () => LocalizationController(sharedPreferences: sl(), dioClient: sl()));
  sl.registerLazySingleton(() => ThemeController(sharedPreferences: sl()));
  sl.registerLazySingleton(() {
    // The client says which storefront this launch is on, and the look is that storefront's.
    sl<DioClient>();
    return ExperienceController(sharedPreferences: sl(), themeController: sl());
  });
  sl.registerFactory(() => GoogleSignInController());
  sl.registerFactory(() => FacebookLoginController());
  sl.registerFactory(() => AddressController(addressServiceInterface: sl()));
  sl.registerFactory(() => WalletController(
      walletServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => CompareController(
      compareServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => LoyaltyPointController(
      loyaltyPointServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => CheckoutController(checkoutServiceInterface: sl()));
  sl.registerFactory(() => LocationController(locationServiceInterface: sl()));
  sl.registerFactory(() => ShippingController(
      shippingServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(
      () => ContactUsController(contactUsServiceInterface: sl()));
  sl.registerFactory(() => ReviewController(reviewServiceInterface: sl()));
  sl.registerFactory(() => SellerProductController(
      sellerProductServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(
      () => OrderDetailsController(orderDetailsServiceInterface: sl()));
  sl.registerFactory(() => RefundController(refundServiceInterface: sl()));
  sl.registerFactory(() => ReOrderController(reOrderServiceInterface: sl()));
  sl.registerFactory(() => RestockController(
      restockServiceInterface: sl(),
      storefrontChangeNotifier: sl<StorefrontChangeNotifier>()));
  sl.registerFactory(() => StorefrontController(
        storefrontServiceInterface: sl(),
        storefrontChoice: StorefrontChoice(sl()),
        // I2-10.6: a choice the server has stopped listing is forgotten right after its answer is stored, and the market it was is kept
        // for a screen to tell the customer once. Inert while storefronts ship dark.
        staleChoice: StaleStorefrontChoice(sl()),
      ));

  //interface
  AddressRepoInterface addressRepoInterface =
      AddressRepository(dioClient: sl());
  sl.registerLazySingleton(() => addressRepoInterface);
  AddressServiceInterface addressServiceInterface =
      AddressService(addressRepoInterface: sl());
  sl.registerLazySingleton(() => addressServiceInterface);

  AuthRepoInterface authRepoInterface =
      AuthRepository(dioClient: sl(), sharedPreferences: sl());
  sl.registerLazySingleton(() => authRepoInterface);
  AuthServiceInterface authServiceInterface =
      AuthService(authRepoInterface: sl());
  sl.registerLazySingleton(() => authServiceInterface);

  BannerRepositoryInterface bannerRepositoryInterface =
      BannerRepository(dioClient: sl(), dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => bannerRepositoryInterface);
  BannerServiceInterface bannerServiceInterface =
      BannerService(bannerRepositoryInterface: sl());
  sl.registerLazySingleton(() => bannerServiceInterface);

  BrandRepoInterface brandRepoInterface =
      BrandRepository(dioClient: sl(), dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => brandRepoInterface);
  BrandServiceInterface brandServiceInterface =
      BrandService(brandRepoInterface: sl());
  sl.registerLazySingleton(() => brandServiceInterface);

  CartRepositoryInterface cartRepositoryInterface =
      CartRepository(dioClient: sl(), dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => cartRepositoryInterface);
  CartServiceInterface cartServiceInterface =
      CartService(cartRepositoryInterface: sl());
  sl.registerLazySingleton(() => cartServiceInterface);

  CategoryRepoInterface categoryRepoInterface =
      CategoryRepository(dioClient: sl(), dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => categoryRepoInterface);
  CategoryServiceInterface categoryServiceInterface =
      CategoryService(categoryRepoInterface: sl());
  sl.registerLazySingleton(() => categoryServiceInterface);

  ChatRepositoryInterface chatRepositoryInterface =
      ChatRepository(dioClient: sl());
  sl.registerLazySingleton(() => chatRepositoryInterface);
  ChatServiceInterface chatServiceInterface =
      ChatService(chatRepositoryInterface: sl());
  sl.registerLazySingleton(() => chatServiceInterface);

  ShippingRepositoryInterface shippingRepositoryInterface =
      ShippingRepository(dioClient: sl());
  sl.registerLazySingleton(() => shippingRepositoryInterface);
  ShippingServiceInterface shippingServiceInterface =
      ShippingService(shippingRepositoryInterface: sl());
  sl.registerLazySingleton(() => shippingServiceInterface);

  CheckoutRepositoryInterface checkoutRepositoryInterface =
      CheckoutRepository(dioClient: sl());
  sl.registerLazySingleton(() => checkoutRepositoryInterface);
  CheckoutServiceInterface checkoutServiceInterface =
      CheckoutService(checkoutRepositoryInterface: sl());
  sl.registerLazySingleton(() => checkoutServiceInterface);

  CompareRepositoryInterface compareRepositoryInterface =
      CompareRepository(dioClient: sl());
  sl.registerLazySingleton(() => compareRepositoryInterface);
  CompareServiceInterface compareServiceInterface =
      CompareService(compareRepositoryInterface: sl());
  sl.registerLazySingleton(() => compareServiceInterface);

  ContactUsRepositoryInterface contactUsRepositoryInterface =
      ContactUsRepository(dioClient: sl());
  sl.registerLazySingleton(() => contactUsRepositoryInterface);
  ContactUsServiceInterface contactUsServiceInterface =
      ContactUsService(contactUsRepositoryInterface: sl());
  sl.registerLazySingleton(() => contactUsServiceInterface);

  CouponRepositoryInterface couponRepositoryInterface =
      CouponRepository(dioClient: sl());
  sl.registerLazySingleton(() => couponRepositoryInterface);
  CouponServiceInterface couponServiceInterface =
      CouponService(couponRepositoryInterface: sl());
  sl.registerLazySingleton(() => couponServiceInterface);

  FlashDealRepositoryInterface flashDealRepositoryInterface =
      FlashDealRepository(dioClient: sl());
  sl.registerLazySingleton(() => flashDealRepositoryInterface);
  FlashDealServiceInterface flashDealServiceInterface =
      FlashDealService(flashDealRepositoryInterface: sl());
  sl.registerLazySingleton(() => flashDealServiceInterface);

  FeaturedDealRepositoryInterface featuredDealRepositoryInterface =
      FeaturedDealRepository(dioClient: sl(), dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => featuredDealRepositoryInterface);
  FeaturedDealServiceInterface featuredDealServiceInterface =
      FeaturedDealService(featuredDealRepositoryInterface: sl());
  sl.registerLazySingleton(() => featuredDealServiceInterface);

  LocationRepositoryInterface locationRepositoryInterface =
      LocationRepository(dioClient: sl());
  sl.registerLazySingleton(() => locationRepositoryInterface);
  LocationServiceInterface locationServiceInterface =
      LocationService(locationRepoInterface: sl());
  sl.registerLazySingleton(() => locationServiceInterface);

  LoyaltyPointRepositoryInterface loyaltyPointRepositoryInterface =
      LoyaltyPointRepository(dioClient: sl());
  sl.registerLazySingleton(() => loyaltyPointRepositoryInterface);
  LoyaltyPointServiceInterface loyaltyPointServiceInterface =
      LoyaltyPointService(loyaltyPointRepositoryInterface: sl());
  sl.registerLazySingleton(() => loyaltyPointServiceInterface);

  NotificationRepositoryInterface notificationRepositoryInterface =
      NotificationRepository(dioClient: sl());
  sl.registerLazySingleton(() => notificationRepositoryInterface);
  NotificationServiceInterface notificationServiceInterface =
      NotificationService(notificationRepositoryInterface: sl());
  sl.registerLazySingleton(() => notificationServiceInterface);

  OnBoardingRepositoryInterface onBoardingRepositoryInterface =
      OnBoardingRepository(dioClient: sl());
  sl.registerLazySingleton(() => onBoardingRepositoryInterface);
  OnBoardingServiceInterface onBoardingServiceInterface =
      OnBoardingService(onBoardingRepositoryInterface: sl());
  sl.registerLazySingleton(() => onBoardingServiceInterface);

  OrderRepositoryInterface orderRepositoryInterface =
      OrderRepository(dioClient: sl());
  sl.registerLazySingleton(() => orderRepositoryInterface);
  OrderServiceInterface orderServiceInterface =
      OrderService(orderRepositoryInterface: sl());
  sl.registerLazySingleton(() => orderServiceInterface);

  OrderDetailsRepositoryInterface orderDetailsRepositoryInterface =
      OrderDetailsRepository(dioClient: sl());
  sl.registerLazySingleton(() => orderDetailsRepositoryInterface);
  OrderDetailsServiceInterface orderDetailsServiceInterface =
      OrderDetailsService(orderDetailsRepositoryInterface: sl());
  sl.registerLazySingleton(() => orderDetailsServiceInterface);

  RefundRepositoryInterface refundRepositoryInterface =
      RefundRepository(dioClient: sl());
  sl.registerLazySingleton(() => refundRepositoryInterface);
  RefundServiceInterface refundServiceInterface =
      RefundService(refundRepositoryInterface: sl());
  sl.registerLazySingleton(() => refundServiceInterface);

  ReOrderRepositoryInterface reOrderRepositoryInterface =
      ReOrderRepository(dioClient: sl());
  sl.registerLazySingleton(() => reOrderRepositoryInterface);
  ReOrderServiceInterface reOrderServiceInterface =
      ReOrderService(reOrderRepositoryInterface: sl());
  sl.registerLazySingleton(() => reOrderServiceInterface);

  ReviewRepositoryInterface reviewRepositoryInterface =
      ReviewRepository(dioClient: sl());
  sl.registerLazySingleton(() => reviewRepositoryInterface);
  ReviewServiceInterface reviewServiceInterface =
      ReviewService(reviewRepositoryInterface: sl());
  sl.registerLazySingleton(() => reviewServiceInterface);

  ProductDetailsRepositoryInterface productDetailsRepositoryInterface =
      ProductDetailsRepository(dioClient: sl());
  sl.registerLazySingleton(() => productDetailsRepositoryInterface);
  ProductDetailsServiceInterface productDetailsServiceInterface =
      ProductDetailsService(productDetailsRepositoryInterface: sl());
  sl.registerLazySingleton(() => productDetailsServiceInterface);

  SellerProductRepositoryInterface sellerProductRepositoryInterface =
      SellerProductRepository(dioClient: sl(), dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => sellerProductRepositoryInterface);
  SellerProductServiceInterface sellerProductServiceInterface =
      SellerProductService(sellerProductRepositoryInterface: sl());
  sl.registerLazySingleton(() => sellerProductServiceInterface);

  ShopRepositoryInterface shopRepositoryInterface =
      ShopRepository(dioClient: sl(), dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => shopRepositoryInterface);
  ShopServiceInterface shopServiceInterface =
      ShopService(shopRepositoryInterface: sl());
  sl.registerLazySingleton(() => shopServiceInterface);

  ProductRepositoryInterface productRepositoryInterface =
      ProductRepository(dioClient: sl(), dataSyncRepoInterface: sl());
  sl.registerLazySingleton(() => productRepositoryInterface);
  ProductServiceInterface productServiceInterface =
      ProductService(productRepositoryInterface: sl());
  sl.registerLazySingleton(() => productServiceInterface);

  ProfileRepositoryInterface profileRepositoryInterface =
      ProfileRepository(dioClient: sl(), sharedPreferences: sl());
  sl.registerLazySingleton(() => profileRepositoryInterface);
  ProfileServiceInterface profileServiceInterface =
      ProfileService(profileRepositoryInterface: sl());
  sl.registerLazySingleton(() => profileServiceInterface);

  SplashRepositoryInterface splashRepositoryInterface =
      SplashRepository(dioClient: sl(), sharedPreferences: sl());
  sl.registerLazySingleton(() => splashRepositoryInterface);
  SplashServiceInterface splashServiceInterface =
      SplashService(splashRepositoryInterface: sl());
  sl.registerLazySingleton(() => splashServiceInterface);

  DynamicThemeRepositoryInterface dynamicThemeRepositoryInterface =
      DynamicThemeRepository(dioClient: sl());
  sl.registerLazySingleton(() => dynamicThemeRepositoryInterface);
  sl.registerLazySingleton(() => SectionForms(dioClient: sl()));
  DynamicThemeServiceInterface dynamicThemeServiceInterface =
      DynamicThemeService(dynamicThemeRepositoryInterface: sl());
  sl.registerLazySingleton(() => dynamicThemeServiceInterface);

  // The renderer registry is a singleton: it is built once from the compiled-in renderer list and
  // read on every section render, and it accumulates the types that arrived with no renderer —
  // which is only useful as a running total for the whole session.
  sl.registerLazySingleton<SectionRendererRegistry>(ThemeEngine.buildRegistry);

  sl.registerLazySingleton(() => DeepLinkResolver(dioClient: sl()));

  SupportTicketRepositoryInterface supportTicketRepositoryInterface =
      SupportTicketRepository(dioClient: sl());
  sl.registerLazySingleton(() => supportTicketRepositoryInterface);
  SupportTicketServiceInterface supportTicketServiceInterface =
      SupportTicketService(supportTicketRepositoryInterface: sl());
  sl.registerLazySingleton(() => supportTicketServiceInterface);

  WishListRepositoryInterface wishListRepositoryInterface =
      WishListRepository(dioClient: sl());
  sl.registerLazySingleton(() => wishListRepositoryInterface);
  WishlistServiceInterface wishlistServiceInterface =
      WishListService(wishListRepositoryInterface: sl());
  sl.registerLazySingleton(() => wishlistServiceInterface);

  WalletRepositoryInterface walletRepositoryInterface =
      WalletRepository(dioClient: sl());
  sl.registerLazySingleton(() => walletRepositoryInterface);
  WalletServiceInterface walletServiceInterface =
      WalletService(walletRepositoryInterface: sl());
  sl.registerLazySingleton(() => walletServiceInterface);

  SearchProductRepositoryInterface searchProductRepositoryInterface =
      SearchProductRepository(dioClient: sl(), sharedPreferences: sl());
  sl.registerLazySingleton(() => searchProductRepositoryInterface);
  SearchProductServiceInterface searchProductServiceInterface =
      SearchProductService(searchProductRepositoryInterface: sl());
  sl.registerLazySingleton(() => searchProductServiceInterface);

  RestockRepositoryInterface restockRepositoryInterface =
      RestockRepository(dioClient: sl());
  sl.registerLazySingleton(() => restockRepositoryInterface);
  RestockServiceInterface restockServiceInterface =
      RestockService(restockRepositoryInterface: sl());
  sl.registerLazySingleton(() => restockServiceInterface);

  StorefrontRepositoryInterface storefrontRepositoryInterface =
      StorefrontRepository(dioClient: sl(), sharedPreferences: sl());
  sl.registerLazySingleton(() => storefrontRepositoryInterface);
  StorefrontServiceInterface storefrontServiceInterface =
      StorefrontService(storefrontRepositoryInterface: sl());
  sl.registerLazySingleton(() => storefrontServiceInterface);

  // DataSyncRepoInterface dataSyncRepoInterface = DataSyncRepo(dioClient: sl(), sharedPreferences: sl());
  // sl.registerLazySingleton(() => dataSyncRepoInterface);
  // DataSyncServiceInterface dataSyncServiceInterface = DataSyncService(dataSyncRepoInterface: sl());
  // sl.registerLazySingleton(() => dataSyncServiceInterface);

  //services
  sl.registerLazySingleton(() => AddressService(addressRepoInterface: sl()));
  sl.registerLazySingleton(() => AuthService(authRepoInterface: sl()));
  sl.registerLazySingleton(
      () => BannerService(bannerRepositoryInterface: sl()));
  sl.registerLazySingleton(() => BrandService(brandRepoInterface: sl()));
  sl.registerLazySingleton(() => CartService(cartRepositoryInterface: sl()));
  sl.registerLazySingleton(() => CategoryService(categoryRepoInterface: sl()));
  sl.registerLazySingleton(() => ChatService(chatRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => ShippingService(shippingRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => CheckoutService(checkoutRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => CompareService(compareRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => ContactUsService(contactUsRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => CouponService(couponRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => FlashDealService(flashDealRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => FeaturedDealService(featuredDealRepositoryInterface: sl()));
  sl.registerLazySingleton(() => LocationService(locationRepoInterface: sl()));
  sl.registerLazySingleton(
      () => LoyaltyPointService(loyaltyPointRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => NotificationService(notificationRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => OnBoardingService(onBoardingRepositoryInterface: sl()));
  sl.registerLazySingleton(() => OrderService(orderRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => OrderDetailsService(orderDetailsRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => RefundService(refundRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => ReOrderService(reOrderRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => ReviewService(reviewRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => ProductDetailsService(productDetailsRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => SellerProductService(sellerProductRepositoryInterface: sl()));
  sl.registerLazySingleton(() => ShopService(shopRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => ProductService(productRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => ProfileService(profileRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => SplashService(splashRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => DynamicThemeService(dynamicThemeRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => SupportTicketService(supportTicketRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => WishListService(wishListRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => WalletService(walletRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => SearchProductService(searchProductRepositoryInterface: sl()));
  sl.registerLazySingleton(
      () => RestockService(restockRepositoryInterface: sl()));
}
