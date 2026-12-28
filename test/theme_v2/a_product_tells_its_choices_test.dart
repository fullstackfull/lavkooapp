import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/cart_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/every_shade_sheet.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';

import '../a_shop_of_fakes.dart' hide NoStorefrontServer;
import '../app_screen_harness.dart';
import 'worn.dart';

const _shades = 12;
const _photo = 'http://127.0.0.1/lips.webp';

/// Twelve shades in two sizes. The big size of a shade costs more, the third shade is gone, and a tenth is taken off all of them.
ProductDetailsModel _product() => ProductDetailsModel.fromJson({
      'id': 7,
      'name': 'Lip colour',
      'slug': 'lip-colour',
      'product_type': 'physical',
      'unit_price': 40,
      'discount': 10,
      'discount_type': 'percent',
      'current_stock': 100,
      'minimum_order_qty': 1,
      'added_by': 'admin',
      'thumbnail_full_url': {'key': 'lips.webp', 'path': _photo, 'status': 200},
      'category_ids': <dynamic>[],
      'images': <dynamic>[],
      'attributes': <dynamic>[],
      'variant_product': 1,
      'purchase_price': 0,
      'request_status': 1,
      'shipping_cost': 0,
      'reviews_count': 0,
      'wish_list_count': 0,
      'reviews': <dynamic>[],
      'colors_formatted': [
        for (var i = 1; i <= _shades; i++)
          {
            'name': 'Shade $i',
            'code': '#A8${(i * 10).toRadixString(16).padLeft(2, '0')}3A'
          },
      ],
      'choice_options': [
        {
          'name': 'choice_1',
          'title': 'Size',
          'options': ['3.5 g', '7 g']
        }
      ],
      'variation': [
        for (var i = 1; i <= _shades; i++) ...[
          {
            'type': 'Shade$i-3.5g',
            'price': 40,
            'sku': 'a$i',
            'qty': i == 3 ? 0 : 5
          },
          {
            'type': 'Shade$i-7g',
            'price': 80,
            'sku': 'b$i',
            'qty': i == 3 ? 0 : 5
          },
        ],
      ],
    });

void main() {
  late ProductDetailsController details;

  Future<void> open(WidgetTester tester, Map<String, String> components,
      {String language = 'en',
      Brightness brightness = Brightness.light,
      double textScale = 1}) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    details = ProductDetailsController(
        productDetailsServiceInterface: LooseProductDetailsService());
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>(
            create: (_) => SplashWithConfig(shopConfig())),
        ChangeNotifierProvider(
            create: (_) => ThemeController(sharedPreferences: preferences)),
        ChangeNotifierProvider(
            create: (_) =>
                AuthController(authServiceInterface: LooseAuthService())),
        ChangeNotifierProvider(
            create: (_) => CartController(cartServiceInterface: null)),
        ChangeNotifierProvider(
            create: (_) => StorefrontController(
                storefrontServiceInterface: NoStorefrontServer(),
                storefrontChoice: StorefrontChoice(preferences))),
        ChangeNotifierProvider.value(value: details),
      ],
      child: wearing(
        lookOf({'components': components}, brightness),
        Align(
            alignment: Alignment.bottomCenter,
            child: CartBottomSheetWidget(product: _product())),
        language: language,
        textScale: textScale,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 600));
  }

  Finder dots(WidgetTester tester) => find.byWidgetPredicate((widget) =>
      widget is Semantics &&
      (widget.properties.label?.startsWith('Shade ') ?? false));

  String chipNote(WidgetTester tester, String option) => tester
      .widgetList<Text>(find.descendant(
          of: find.widgetWithText(LavkooChip, option),
          matching: find.byType(Text)))
      .last
      .data!;

  testWidgets('a shade without a picture of its own is shown on the product\'s',
      (tester) async {
    await open(tester, const {});

    expect(
        find.byWidgetPredicate(
            (widget) => widget is CustomImageWidget && widget.image == _photo),
        findsOneWidget);
  });

  testWidgets(
      'every shade stands on the page and no price in an option until the look asks',
      (tester) async {
    await open(tester, const {});

    expect(dots(tester), findsNWidgets(_shades));
    expect(find.textContaining('+'), findsNothing);
    expect(chipNote(tester, '7 g'), '7 g');
  });

  testWidgets(
      'a line of shades counts the rest, and the list chooses for the page',
      (tester) async {
    await open(tester, const {'page_shades': 'sheet'});
    final shown = dots(tester).evaluate().length;
    expect(shown, inInclusiveRange(4, _shades - 1));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('+${_shades - shown}'));
    await tester.pumpAndSettle();
    final list = find.byType(EveryShadeSheet);
    expect(find.descendant(of: list, matching: find.text('SR 135.00')),
        findsWidgets,
        reason: 'the price of the small size, a tenth less');
    expect(
        find.descendant(
            of: list, matching: find.text(words('en', 'out_of_stock'))),
        findsOneWidget);

    await tester.scrollUntilVisible(find.text('Shade 10'), 120,
        scrollable:
            find.descendant(of: list, matching: find.byType(Scrollable)));
    await tester.ensureVisible(find.text('Shade 10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shade 10'));
    await tester.pumpAndSettle();
    expect(find.text('10  Shade 10'), findsOneWidget,
        reason: 'the one that is looked at is laid on over the palette');
    expect(details.variantIndex, 0,
        reason: 'nothing is chosen before the button');

    await tester.tap(find.text(words('en', 'choose_this_shade')));
    await tester.pumpAndSettle();
    expect(list, findsNothing);
    expect(details.variantIndex, 9);
    expect(find.text('Shade 10'), findsOneWidget);
    expect(dots(tester), findsNWidgets(shown),
        reason: 'the chosen one took a place on the line');
  });

  testWidgets(
      'a shade of which nothing is left says so over the palette, which stays in its place',
      (tester) async {
    await open(tester, const {'page_shades': 'sheet'});
    await tester.tap(find.textContaining('+'));
    await tester.pumpAndSettle();
    final sheet = find.byType(EveryShadeSheet);
    Finder said(String key) =>
        find.descendant(of: sheet, matching: find.text(words('en', key)));
    final place = tester.getTopLeft(find.text('Shade 2'));
    expect(said('in_stock'), findsOneWidget);
    expect(said('out_of_stock'), findsOneWidget);

    await tester.tap(find.text('Shade 3'));
    await tester.pumpAndSettle();
    expect(find.text('3  Shade 3'), findsOneWidget);
    expect(said('in_stock'), findsNothing);
    expect(said('out_of_stock'), findsNWidgets(2));
    expect(tester.getTopLeft(find.text('Shade 2')), place);
  });

  testWidgets('a list that is closed leaves the shade as it was',
      (tester) async {
    await open(tester, const {'page_shades': 'sheet'});
    await tester.tap(find.textContaining('+'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shade 2'));
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.byType(EveryShadeSheet), findsNothing);
    expect(details.variantIndex, 0);
  });

  testWidgets('an option tells the price the sheet asks once it is chosen',
      (tester) async {
    await open(tester, const {'option_prices': 'inside'});

    expect(chipNote(tester, '3.5 g'), 'SR 135.00');
    expect(chipNote(tester, '7 g'), 'SR 270.00');
    await tester.tap(find.widgetWithText(LavkooChip, '7 g'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('SR 270.00'), findsWidgets);
    expect(find.text('SR 270.00').evaluate().length, greaterThan(1),
        reason: 'the option and the sheet say the same');
  });

  for (final (language, brightness, textScale) in [
    ('ar', Brightness.light, 1.0),
    ('en', Brightness.dark, 1.6),
  ]) {
    testWidgets('both fit a phone in $language, $brightness, $textScale',
        (tester) async {
      await open(
          tester, const {'page_shades': 'sheet', 'option_prices': 'inside'},
          language: language, brightness: brightness, textScale: textScale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.textContaining('+'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(EveryShadeSheet), findsOneWidget);
    });
  }
}
