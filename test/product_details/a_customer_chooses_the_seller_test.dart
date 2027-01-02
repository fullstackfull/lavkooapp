import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/domain/models/shared_card.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:syriapharmacy/features/product_details/widgets/other_sellers.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import '../theme_v2/what_is_drawn.dart';
import '../theme_v2/worn.dart';

class _Shop extends Fake implements ProductDetailsServiceInterface {}

Map<String, dynamic> _offer(int id, String seller,
        {double price = 50,
        double delivery = 10,
        bool isThis = false,
        bool isThere = true,
        bool isOpen = true,
        List<Map<String, dynamic>> variants = const []}) =>
    {
      'product_id': id,
      'slug': 'lamp-$id',
      'is_this': isThis,
      'is_first': id == 2,
      'seller': {'id': id, 'name': seller, 'rating': 4.5, 'reviews': 3},
      'price': price,
      'price_before': price,
      'delivery': delivery,
      'total': price + delivery,
      'can_be_bought': isThere && isOpen,
      'in_stock': isThere,
      'variants': variants,
    };

Map<String, dynamic> _card(List<Map<String, dynamic>> offers) => {
      'id': 9,
      'name': 'Lamp',
      'sellers': offers.length,
      'rating': 4.3,
      'reviews': 7,
      'order': ['price', 'rating', 'age', 'something newer'],
      'offers': offers,
    };

ProductDetailsModel _lamp(int id) => ProductDetailsModel.fromJson({
      'id': id,
      'name': 'Lamp',
      'slug': 'lamp-$id',
      'product_type': 'physical',
      'unit_price': 50,
      'current_stock': 5,
      'purchase_price': 0,
      'discount': 0,
      'discount_type': 'flat',
      'variant_product': 1,
      'attributes': [1],
      'request_status': 1,
      'minimum_order_qty': 1,
      'reviews_count': 0,
      'wish_list_count': 0,
      'choice_options': [
        {
          'name': 'choice_1',
          'title': 'Size',
          'options': ['S', 'L']
        }
      ],
      'variation': [
        {'type': 'S', 'price': 50, 'sku': 's', 'qty': 5},
        {'type': 'L', 'price': 60, 'sku': 'l', 'qty': 5},
      ],
    });

void main() {
  setUpAll(readTheAppsLetters);
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> open(WidgetTester tester, Widget page,
      {String language = 'en', double textScale = 1}) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        ChangeNotifierProvider(
            create: (_) => ProductDetailsController(
                productDetailsServiceInterface: _Shop())),
      ],
      child: wearing(lookOf(), SingleChildScrollView(child: page),
          language: language, textScale: textScale),
    ));
    await tester.pumpAndSettle();
  }

  test(
      'a server that does not know of cards, or a product that stands alone, has none',
      () {
    for (final told in [null, 'x', <String, dynamic>{}, _card([])]) {
      expect(SharedCard.of(told), isNull);
    }
    expect(_lamp(1).card, isNull);
    expect(Product.fromJson({'id': 1}).card, isNull);
  });

  for (final language in ['en', 'ar']) {
    testWidgets(
        'every seller stands there with a price, and one is chosen, $language',
        (tester) async {
      final card = SharedCard.of(_card([
        _offer(2, 'Lamp house'),
        _offer(1, 'بيت الضوء', price: 70, isThis: true),
        _offer(3, 'Old lamps', isThere: false),
        _offer(4, 'Asleep', isOpen: false),
      ]))!;
      await open(
          tester, OtherSellers(card: card, choice: ProductChoice(_lamp(1))),
          language: language, textScale: 1.3);

      for (final seller in ['Lamp house', 'بيت الضوء', 'Old lamps', 'Asleep']) {
        expect(find.text(seller), findsOneWidget);
      }
      expect(find.text(words(language, 'out_of_stock')), findsOneWidget);
      expect(find.text(words(language, 'shop_is_closed_now')), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_checked_rounded), findsOneWidget);
      expect(find.textContaining(words(language, 'no_paid_place')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      await leave(tester);
    });
  }

  testWidgets(
      'each seller asks for the kind that is chosen, or does not sell it',
      (tester) async {
    final card = SharedCard.of(_card([
      _offer(1, 'Ours', isThis: true, variants: [
        {'of_this': 'S', 'type': 'S', 'price': 50, 'in_stock': true},
        {'of_this': 'L', 'type': 'L', 'price': 60, 'in_stock': true},
      ]),
      _offer(2, 'Theirs', variants: [
        {'of_this': 'L', 'type': 'Large', 'price': 41.5, 'in_stock': true},
      ]),
    ]))!;
    await open(
        tester, OtherSellers(card: card, choice: ProductChoice(_lamp(1))));
    expect(find.text(words('en', 'not_in_this_kind')), findsOneWidget);

    await open(
        tester,
        OtherSellers(
            card: card, choice: ProductChoice(_lamp(1), options: [1])));
    expect(find.text(words('en', 'not_in_this_kind')), findsNothing);
    expect(find.textContaining('41', findRichText: true), findsOneWidget);
    await leave(tester);
  });

  test('the kind chosen at one seller is chosen at the next, and only there',
      () {
    final controller =
        ProductDetailsController(productDetailsServiceInterface: _Shop())
          ..wish(productId: 2, kind: 'L');

    expect(controller.choiceOf(_lamp(3)).kind, 'S');
    expect(controller.choiceOf(_lamp(2)).kind, 'L');
    controller.wish(productId: 2, kind: 'a kind that is gone');
    expect(controller.choiceOf(_lamp(2)).kind, 'S');
  });

  testWidgets('a card says how many sell it and what all their customers gave',
      (tester) async {
    await open(
        tester,
        SizedBox(
            width: 180,
            child: ProductWidget(
                productModel: Product.fromJson({
              'id': 1,
              'name': 'Lamp',
              'slug': 'lamp',
              'product_type': 'physical',
              'unit_price': 56,
              'discount': 0,
              'current_stock': 5,
              'min_qty': 1,
              'review_count': 1,
              'reviews_avg_rating': 1,
              'card': {'id': 9, 'sellers': 3, 'rating': 4.3, 'reviews': 7},
            }))));
    expect(find.text('3 sellers'), findsOneWidget);
    expect(find.textContaining('4.3', findRichText: true), findsWidgets);
    await leave(tester);
  });
}
