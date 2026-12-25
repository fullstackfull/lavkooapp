import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/dynamic_theme_service_interface.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';

/// A build with storefronts on writes a price in the currency of the storefront the customer is on, which the price helper asks the storefront controller for; the renderers cannot
/// draw a price without one above them. The server is never asked: the matrix proves how a section is drawn, not what the server said about a storefront.
class NoStorefrontServer implements StorefrontServiceInterface {
  @override
  Future<bool> refreshStorefronts() async => false;
}

class FakeThemeService implements DynamicThemeServiceInterface {
  @override
  Future<void> dropCachedPayloads() async {}

  @override
  Future<ThemeRevision> getRevision() async => ThemeRevision.none;

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload({
    String page = 'home',
    String? knownChecksum,
  }) async =>
      ApiResponseModel.withSuccess(null);

  @override
  Future<ThemePayload?> getCachedPayload({String page = 'home'}) async => null;

  /// Answers each section's data source with the shape the real endpoint uses.
  @override
  Future<ApiResponseModel> getSectionData(SectionSource source) async {
    final endpoint = source.endpoint ?? '';

    if (endpoint.contains('deal-of-the-day')) {
      // The real endpoint answers with ONE formatted product, not a wrapper.
      return ApiResponseModel.withSuccess(
          FakeResponse(_product(1, 'Deal of the day')));
    }
    if (endpoint.contains('/products') ||
        endpoint.contains('deals') ||
        endpoint.contains('flash')) {
      return ApiResponseModel.withSuccess(FakeResponse({
        'total_size': 4,
        'products': [for (var i = 1; i <= 4; i++) _product(i, 'Product $i')],
      }));
    }
    if (endpoint.contains('categories')) {
      return ApiResponseModel.withSuccess(FakeResponse([
        for (var i = 1; i <= 6; i++)
          {'id': i, 'name': 'فئة $i', 'slug': 'cat-$i'},
      ]));
    }
    if (endpoint.contains('brands')) {
      return ApiResponseModel.withSuccess(FakeResponse([
        for (var i = 1; i <= 5; i++)
          {'id': i, 'name': 'Brand $i', 'slug': 'brand-$i'},
      ]));
    }
    if (endpoint.contains('coupon')) {
      return ApiResponseModel.withSuccess(FakeResponse({
        'coupons': [
          {
            'code': 'SAVE10',
            'discount': 10,
            'discount_type': 'percentage',
            'title': 'خصم ١٠٪'
          },
          {
            'code': 'FREE5K',
            'discount': 5000,
            'discount_type': 'amount',
            'title': ''
          },
        ],
      }));
    }
    if (endpoint.contains('seller')) {
      return ApiResponseModel.withSuccess(FakeResponse({
        'sellers': [
          for (var i = 1; i <= 4; i++)
            {
              'id': i,
              'shop': {'id': i, 'name': 'متجر $i', 'slug': 'shop-$i'}
            },
        ],
      }));
    }
    return ApiResponseModel.withError('no_fixture_for_$endpoint');
  }

  static Map<String, dynamic> _product(int id, String name) => {
        'id': id,
        'name': name,
        'slug': 'product-$id',
        'unit_price': 1500,
        'discount': 0,
        'discount_type': 'flat',
        'current_stock': 10,
        'min_qty': 1,
        'reviews_count': 3,
        'rating': [
          {'average': '4.500000000000', 'product_id': id}
        ],
      };
}

/// Loose fakes for the service interfaces the product card's providers require.
///
/// `noSuchMethod` answers null for anything not overridden: the card's BUILD path only touches a
/// handful of members, and a test that had to implement forty unrelated methods per interface
/// would drown the thing it verifies. A member the build actually calls gets a real override —
/// discovered by the test failing, which is exactly the coverage wanted.
class LooseAuthService implements AuthServiceInterface {
  @override
  bool isLoggedIn() => false;

  @override
  Future<dynamic> getGuestId() async => '1';

  @override
  String? getGuestIdToken() => '1';

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class LooseProductDetailsService implements ProductDetailsServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class LooseSearchService implements SearchProductServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// The smallest object the repository layer's Response contract needs here.
class FakeResponse {
  FakeResponse(this.data);
  final dynamic data;
  final int? statusCode = 200;
}

/// What the sections of a theme ask the app for, with nobody behind it.
List<SingleChildWidget> aShopOfFakes(DynamicThemeController controller,
        SectionRendererRegistry registry, SharedPreferences prefs) =>
    [
      ChangeNotifierProvider<DynamicThemeController>.value(value: controller),
      Provider<SectionRendererRegistry>.value(value: registry),
      ChangeNotifierProvider(
          create: (_) => LocalizationController(
              sharedPreferences: prefs, dioClient: null)),
      ChangeNotifierProvider(
          create: (_) => ThemeController(sharedPreferences: prefs)),
      ChangeNotifierProvider(
          create: (_) => SplashController(splashServiceInterface: null)),
      ChangeNotifierProvider(
          create: (_) =>
              AuthController(authServiceInterface: LooseAuthService())),
      ChangeNotifierProvider(
          create: (_) => WishListController(wishlistServiceInterface: null)),
      ChangeNotifierProvider(
          create: (_) => CartController(cartServiceInterface: null)),
      ChangeNotifierProvider(
          create: (_) => ProductDetailsController(
              productDetailsServiceInterface: LooseProductDetailsService())),
      ChangeNotifierProvider(
          create: (_) => SearchProductController(
              searchProductServiceInterface: LooseSearchService())),
      if (StorefrontConfig.enabled)
        ChangeNotifierProvider<StorefrontController>(
            create: (_) => StorefrontController(
                storefrontServiceInterface: NoStorefrontServer(),
                storefrontChoice: StorefrontChoice(prefs))),
    ];
