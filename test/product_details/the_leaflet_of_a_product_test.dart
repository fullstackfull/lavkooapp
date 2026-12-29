import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/screens/specification_screen.dart';
import 'package:syriapharmacy/features/product_details/widgets/leaflet.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import '../theme_v2/what_is_drawn.dart';
import '../theme_v2/worn.dart';

const _words = '<p>Shake it, then press it once onto the back of the hand.</p>';

/// The page of a product with [_words] lies under the leaflet.
class _OpenProduct extends ProductDetailsController {
  _OpenProduct()
      : super(productDetailsServiceInterface: LooseProductDetailsService());

  @override
  ProductDetailsModel? get productDetailsModel => ProductDetailsModel.fromJson({
        'id': 7,
        'name': 'Rose water mist',
        'slug': 'rose-water-mist',
        'details': _words,
        'product_type': 'physical',
        'unit_price': 40,
        'purchase_price': 0,
        'discount': 0,
        'discount_type': 'percent',
        'current_stock': 9,
        'minimum_order_qty': 1,
        'shipping_cost': 0,
        'request_status': 1,
        'variant_product': 0,
        'reviews_count': 0,
        'wish_list_count': 0,
        'added_by': 'admin',
        for (final list in const [
          'category_ids',
          'images',
          'attributes',
          'reviews',
          'colors_formatted',
          'choice_options',
          'variation',
        ])
          list: <dynamic>[],
      });
}

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> open(WidgetTester tester, String words,
      {String language = 'en',
      Brightness light = Brightness.light,
      double width = 390,
      double textScale = 1,
      bool isReduced = false}) async {
    tester.view.physicalSize = Size(width, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        ChangeNotifierProvider<ProductDetailsController>(
            create: (_) => _OpenProduct()),
      ],
      child: wearing(
          lookOf(const {}, light), SpecificationScreen(specification: words),
          language: language, textScale: textScale, isReduced: isReduced),
    ));
    await tester.pump();
  }

  double heightOf(WidgetTester tester) =>
      tester.getSize(find.byType(Leaflet)).height;

  for (final (language, light, width, textScale) in const [
    ('en', Brightness.light, 390.0, 1.0),
    ('ar', Brightness.dark, 360.0, 1.3),
    ('ar', Brightness.light, 320.0, 2.0),
  ]) {
    testWidgets(
        'it opens once and then lies open, $language, ${light.name}, $width, '
        '$textScale', (tester) async {
      await open(tester, _words * 6,
          language: language, light: light, width: width, textScale: textScale);
      final folded = heightOf(tester);
      await tester.pump(const Duration(seconds: 2));

      expect(tester.takeException(), isNull);
      expect(heightOf(tester), greaterThan(folded * 2));
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      await leave(tester);
    });
  }

  testWidgets('it is read as its own language is', (tester) async {
    for (final (language, words, direction) in const [
      ('en', '<p><b>للاستعمال</b> الخارجي فقط.</p>', TextDirection.rtl),
      ('ar', _words, TextDirection.ltr),
    ]) {
      await open(tester, words, language: language);
      await tester.pump(const Duration(seconds: 2));
      final written = find.descendant(
          of: find.byType(Leaflet), matching: find.byType(RichText));
      expect(Directionality.of(tester.element(written.first)), direction,
          reason: 'on a page in $language');
      await leave(tester);
    }
  });

  testWidgets('it lies open at once for whoever asked for less movement',
      (tester) async {
    await open(tester, _words, isReduced: true);
    final first = heightOf(tester);
    await tester.pump(const Duration(seconds: 2));

    expect(heightOf(tester), first);
    await leave(tester);
  });

  testWidgets('the product stands over its own leaflet and over no other',
      (tester) async {
    for (final (words, isIts) in const [
      (_words, true),
      ('<p>Of something else.</p>', false),
    ]) {
      await open(tester, words);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Rose water mist', findRichText: true),
          isIts ? findsOneWidget : findsNothing);
    }
    await leave(tester);
  });
}
