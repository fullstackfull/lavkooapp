import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:syriapharmacy/features/product_details/widgets/bought_together.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import '../theme_v2/what_is_drawn.dart';
import '../theme_v2/worn.dart';

Map<String, dynamic> _told(int id, String name, double price,
        {int stock = 9,
        int least = 1,
        List<Map<String, dynamic>> kinds = const [],
        List<String> sizes = const []}) =>
    {
      'id': id,
      'name': name,
      'slug': 'product-$id',
      'added_by': 'admin',
      'user_id': 1,
      'product_type': 'physical',
      'unit_price': price,
      'purchase_price': 0,
      'request_status': 1,
      'discount': 0,
      'discount_type': 'flat',
      'minimum_order_qty': least,
      'current_stock': stock,
      'variant_product': 0,
      'attributes': <int>[],
      'variation': kinds,
      'choice_options': [
        if (sizes.isNotEmpty)
          {'name': 'choice_1', 'title': 'Size', 'options': sizes}
      ],
    };

class _Shop extends Fake implements ProductDetailsServiceInterface {
  int asked = 0;

  @override
  Future<ApiResponseModel> getBoughtTogether(String slug) async {
    asked++;

    return answered({
      'products': [
        _told(2, 'Lip liner', 20, least: 2, sizes: [
          '3 g',
          '7 g'
        ], kinds: [
          {'type': '3g', 'price': 20, 'sku': 'a', 'qty': 1},
          {'type': '7g', 'price': 30, 'sku': 'b', 'qty': 6},
        ]),
        _told(3, 'Sold out balm', 15, stock: 0),
        _told(4, 'Lip mask', 25),
      ]
    });
  }
}

class _Basket extends CartController {
  _Basket() : super(cartServiceInterface: null);

  final sent = <(int?, int?, List<int>?)>[];
  int? refuses;

  @override
  Future<ApiResponseModel> addToCartAPI(CartModelBody cart,
      BuildContext context, List<ChoiceOptions> choices, List<int>? variations,
      {int buyNow = 0,
      int? shippingMethodExist,
      int? shippingMethodId,
      bool isQuiet = false}) async {
    sent.add((cart.productId, cart.quantity, variations));

    return ApiResponseModel.withSuccess(Response<dynamic>(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: cart.productId == refuses
            ? {'status': 0, 'message': 'No more of it'}
            : {'status': 1, 'message': 'Added'}));
  }
}

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  late _Shop shop;
  late _Basket basket;

  Future<void> open(WidgetTester tester,
      {bool isOffered = true, String language = 'en'}) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    shop = _Shop();
    basket = _Basket();
    final page = ProductDetailsModel.fromJson(_told(1, 'Lip colour', 40));
    await tester.pumpWidget(MultiProvider(
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        ChangeNotifierProvider<SplashController>(
            create: (_) => SplashWithConfig(
                ConfigModel()..features = {'bought_together': isOffered})),
        ChangeNotifierProvider<CartController>.value(value: basket),
        ChangeNotifierProvider(
            create: (_) =>
                ProductDetailsController(productDetailsServiceInterface: shop)),
      ],
      child: wearing(
          lookOf(),
          SingleChildScrollView(
              child: BoughtTogether(choice: ProductChoice(page))),
          language: language),
    ));
    await tester.pumpAndSettle();
  }

  for (final language in ['en', 'ar']) {
    testWidgets('all of them go into the basket with one touch, $language',
        (tester) async {
      await open(tester, language: language);
      expect(tester.takeException(), isNull);
      expect(find.text('Sold out balm'), findsNothing);

      await tester.tap(find.text(words(language, 'add_them_to_the_cart')));
      await tester.pumpAndSettle();
      expect(
          basket.sent.map((one) => (one.$1, one.$2)), [(1, 1), (2, 2), (4, 1)]);
      expect(basket.sent[1].$3, [1],
          reason: 'the first kind of which its least number is left');
      await leave(tester);
    });
  }

  testWidgets('one that is not wanted stays out, and a refusal is said',
      (tester) async {
    await open(tester);
    basket.refuses = 4;
    await tester.tap(find.bySemanticsLabel('Lip liner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(words('en', 'add_them_to_the_cart')));
    await tester.pumpAndSettle();

    expect(basket.sent.map((one) => one.$1), [1, 4]);
    expect(find.textContaining('No more of it'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a shop that does not offer it is not asked', (tester) async {
    await open(tester, isOffered: false);
    expect(shop.asked, 0);
    expect(find.text(words('en', 'bought_together')), findsNothing);
    await leave(tester);
  });
}
