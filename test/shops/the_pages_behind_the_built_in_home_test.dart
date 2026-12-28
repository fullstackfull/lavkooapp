import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/domain/services/product_service_interface.dart';
import 'package:syriapharmacy/features/product/screens/most_searched_screen.dart';
import 'package:syriapharmacy/features/product/widgets/under_the_lens.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/domain/models/more_store_model.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_again_from_recent_store_model.dart';
import 'package:syriapharmacy/features/shop/screens/other_shops_screen.dart';
import 'package:syriapharmacy/features/shop/screens/shops_again_screen.dart';
import 'package:syriapharmacy/features/shop/widgets/carrier_bag.dart';
import 'package:syriapharmacy/features/shop/widgets/hung_out_sign.dart';
import 'package:syriapharmacy/features/shop/widgets/other_shop.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import '../theme_v2/what_is_drawn.dart';
import '../theme_v2/worn.dart';

MostPopularStoreModel _shop(int at, {bool isShut = false}) =>
    MostPopularStoreModel.fromJson({
      'id': 100 + at,
      'seller_id': at,
      'name': at.isEven ? 'دار العطور $at' : 'Rose House $at',
      'slug': 'shop-$at',
      'temporary_close': isShut,
      'vacation_status': false,
    });

Map<String, dynamic> _aProduct(int id) => {
      'id': id,
      'name': id.isEven ? 'سيروم الصبار للوجه $id' : 'Lipstick of roses $id',
      'slug': 'product-$id',
      'unit_price': 1234.5,
      'discount': id % 3 == 0 ? 10 : 0,
      'discount_type': 'percent',
      'product_type': 'physical',
      'current_stock': 10,
      'min_qty': 1,
      'reviews_count': 0,
    };

/// Two lists of the same answer: ten products of which the first three are handed out at a time.
class _Products implements ProductServiceInterface {
  final List<int> asked = [];

  @override
  Future<ApiResponseModel<T>> getMostSearchingProductList<T>(
      {int? offset, dynamic source}) async {
    asked.add(offset ?? 0);
    return ApiResponseModel<T>.withError('no_answer');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FoundProducts extends ProductController {
  _FoundProducts(this.found) : super(productServiceInterface: _Products());

  final ProductModel? found;

  @override
  ProductModel? get mostSearchingProduct => found;
}

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> open(WidgetTester tester, Widget page,
      {required List<SingleChildWidget> with_,
      String language = 'en',
      Brightness light = Brightness.light,
      double width = 390,
      double textScale = 1,
      bool isReduced = false}) async {
    tester.view.physicalSize = Size(width, 780);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 24);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        ...with_,
      ],
      child: wearing(lookOf(const {}, light), page,
          language: language, textScale: textScale, isReduced: isReduced),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
  }

  List<SingleChildWidget> theLane(List<MostPopularStoreModel> shops) => [
        ChangeNotifierProvider<ShopController>(
            create: (_) => ShopController(shopServiceInterface: null)
              ..moreStoreList = shops),
      ];

  List<SingleChildWidget> theBags(List<ShopAgainFromRecentStoreModel> bought) =>
      [
        ChangeNotifierProvider<SellerProductController>(
            create: (_) =>
                SellerProductController(sellerProductServiceInterface: null)
                  ..shopAgainFromRecentStoreList = bought),
      ];

  List<SingleChildWidget> theGlass(int products, {bool isOnItsWay = false}) => [
        ChangeNotifierProvider<ProductController>(
            create: (_) => _FoundProducts(isOnItsWay
                ? null
                : ProductModel.fromJson({
                    'total_size': products,
                    'limit': 10,
                    'offset': 1,
                    'products': [
                      for (var id = 1; id <= products; id++) _aProduct(id)
                    ],
                  }))),
      ];

  final bought = [
    for (final (at, isOfTheHouse) in [false, true, false].indexed)
      ShopAgainFromRecentStoreModel.fromJson({
        'id': at,
        'name': 'Hand cream $at',
        'slug': 'hand-cream-$at',
        'unit_price': 75.5,
        'user_id': 3,
        'reviews_count': 0,
        'added_by': isOfTheHouse ? 'admin' : 'seller',
        if (!isOfTheHouse)
          'seller': {
            'id': 3 + at,
            'pos_status': 0,
            'minimum_order_amount': 0,
            'free_delivery_status': 0,
            'free_delivery_over_amount': 0,
            'shop': {
              'id': 30 + at,
              'seller_id': 3 + at,
              'name': 'Rose House $at',
              'slug': 'rose-house-$at',
            }
          },
      }),
  ];

  for (final (language, light, width, textScale) in const [
    ('en', Brightness.light, 390.0, 1.0),
    ('ar', Brightness.dark, 360.0, 1.3),
    ('ar', Brightness.light, 320.0, 2.0),
  ]) {
    final worn = '$language, ${light.name}, $width, $textScale';

    testWidgets('the other shops hang their signs out into one lane, $worn',
        (tester) async {
      await open(tester, const OtherShopsScreen(),
          with_: theLane([for (var at = 1; at <= 5; at++) _shop(at)]),
          language: language,
          light: light,
          width: width,
          textScale: textScale);

      expect(tester.takeException(), isNull);
      final signs =
          tester.widgetList<HungOutSign>(find.byType(HungOutSign)).toList();
      expect(signs, hasLength(5));
      expect([for (final sign in signs) sign.isFromTheStart],
          [true, false, true, false, true]);
      await leave(tester);
    });

    testWidgets('the shops bought from stand as bags on boards, $worn',
        (tester) async {
      await open(tester, const ShopsAgainScreen(),
          with_: theBags(bought),
          language: language,
          light: light,
          width: width,
          textScale: textScale);

      expect(tester.takeException(), isNull);
      expect(find.byType(CarrierBag), findsAtLeastNWidgets(2));
      expect(
          find.text(words(language, 'visit_again')), findsAtLeastNWidgets(2));
      await leave(tester);
    });

    testWidgets('what is looked for most lies under a reading glass, $worn',
        (tester) async {
      await open(tester, const MostSearchedScreen(),
          with_: theGlass(4),
          language: language,
          light: light,
          width: width,
          textScale: textScale);

      expect(tester.takeException(), isNull);
      expect(
          tester.widget<UnderTheLens>(find.byType(UnderTheLens)).product.id, 1);
      expect(find.byType(OrderRoundButton), findsAtLeastNWidgets(1));
      await leave(tester);
    });
  }

  test('the way to one of the other shops leads to its seller', () {
    final way = Uri.parse(visitShop(_shop(7), action: null));

    expect(way.queryParameters['slug'], 'shop-7');
    expect(way.queryParameters['sellerId'], '7',
        reason: 'the shop has a number of its own, and its page writes to the '
            'seller of the number it is given');
  });

  testWidgets('a shop that is shut says so beside its sign', (tester) async {
    await open(tester, const OtherShopsScreen(),
        with_: theLane([_shop(1), _shop(2, isShut: true)]));

    final shut = words('en', 'temporary_closed');
    expect(find.text(shut), findsOneWidget);
    expect([
      for (final sign
          in tester.widgetList<HungOutSign>(find.byType(HungOutSign)))
        sign.shut
    ], [
      null,
      shut
    ]);
    await leave(tester);
  });

  testWidgets('the signs have come to rest after two seconds', (tester) async {
    await open(tester, const OtherShopsScreen(),
        with_: theLane([_shop(1), _shop(2)]));

    expect(SchedulerBinding.instance.transientCallbackCount, 0);
    await leave(tester);
  });

  testWidgets(
      'the glass lies where it belongs at once for whoever asked for '
      'less movement', (tester) async {
    await open(tester, const MostSearchedScreen(),
        with_: theGlass(1), isReduced: true);

    expect(
        tester
            .widget<TweenAnimationBuilder<double>>(find.descendant(
                of: find.byType(UnderTheLens),
                matching: find.byType(TweenAnimationBuilder<double>)))
            .duration,
        Duration.zero);
    await leave(tester);
  });

  testWidgets('its page has its shape before the products are there',
      (tester) async {
    await open(tester, const MostSearchedScreen(),
        with_: theGlass(0, isOnItsWay: true));

    expect(tester.takeException(), isNull);
    expect(find.byType(UnderTheLens), findsNothing);
    await leave(tester);
  });
}
