import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_shade_picker.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// What the look of the shop says about a product's card, and that nothing of it is there until it is
/// chosen.
void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Map<String, dynamic> aProduct({int shades = 0, int stock = 9}) => {
        'id': 1,
        'name': 'Lip colour',
        'slug': 'lip',
        'product_type': 'physical',
        'unit_price': 56,
        'discount': 0,
        'discount_type': 'flat',
        'current_stock': stock,
        'min_qty': 1,
        'thumbnail_full_url': {
          'path': 'http://shop.test/front.jpg',
          'status': 200
        },
        'colors_formatted': [
          for (var at = 0; at < shades; at++)
            {
              'name': 'Shade $at',
              'code': '#${(0x7A1F2B + at * 512).toRadixString(16)}'
            },
        ],
        'color_images_full_url': [
          {
            'color': '7A212B',
            'image_name': {'path': 'http://shop.test/second.jpg', 'status': 200}
          },
          {'color': null, 'image_name': null},
        ],
      };

  Future<void> page(
      WidgetTester tester, Map<String, dynamic> components, Widget child,
      {String language = 'en'}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: aShopOfFakes(
          DynamicThemeController(
              dynamicThemeServiceInterface: FakeThemeService()),
          ThemeEngine.buildRegistry(),
          await SharedPreferences.getInstance()),
      child: wearing(lookOf({'components': components}), child,
          language: language),
    ));
    await tester.pump(const Duration(seconds: 1));
  }

  Widget card(Map<String, dynamic> product) => Center(
        child: SizedBox(
            width: 172,
            height: 380,
            child: ProductWidget(productModel: Product.fromJson(product))),
      );
  String photo(WidgetTester tester) =>
      tester.widget<CustomImageWidget>(find.byType(CustomImageWidget).first).image;

  group('shades that are picked on the card', () {
    testWidgets('are three and how many more, and each shows its own photo',
        (tester) async {
      await page(tester, {'shades': 'pick'}, card(aProduct(shades: 6)));
      expect(find.text('Shades: 6'), findsNothing,
          reason: 'not told a second time on the photo');
      expect(find.text('+3'), findsOneWidget);
      for (var at = 0; at < 3; at++) {
        final size = tester.getSize(find.bySemanticsLabel('Shade $at'));
        expect(size.height, 44);
        expect(size.width, greaterThan(32));
      }

      await tester.tap(find.bySemanticsLabel('Shade 1'));
      await tester.pump();
      expect(photo(tester), 'http://shop.test/second.jpg');
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Shade 2'));
      await tester.pump();
      expect(photo(tester), 'http://shop.test/front.jpg',
          reason: 'a shade without a photo leaves the first one');

      await tester.tap(find.bySemanticsLabel('Shade 2'));
      await tester.pump();
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(tester.takeException(), isNull);
      await leave(tester);
    });

    testWidgets('are not there where there is no choice or another look',
        (tester) async {
      for (final (look, product) in [
        ({'shades': 'pick'}, aProduct(shades: 1)),
        ({'shades': 'pick'}, aProduct(shades: 6, stock: 0)),
        (<String, dynamic>{}, aProduct(shades: 6)),
        ({'shades': 'dots'}, aProduct(shades: 6)),
      ]) {
        await page(tester, look, card(product));
        expect(find.byType(LavkooShadePicker), findsNothing);
        await leave(tester);
      }
    });

    testWidgets('are given their room in a row of cards that are level',
        (tester) async {
      late double plain, picked;
      await page(tester, const {}, Builder(builder: (context) {
        plain = LavkooProductCard.heightOf(context, lookOf(), 180);
        picked = LavkooProductCard.heightOf(
            context,
            lookOf({
              'components': {'shades': 'pick'}
            }),
            180);
        return const SizedBox();
      }));
      expect(picked - plain, LavkooShadePicker.height);
      await leave(tester);
    });

    testWidgets('go along into the sheet of the basket', (tester) async {
      late BuildContext somewhere;
      await page(tester, const {}, Builder(builder: (context) {
        somewhere = context;
        return const SizedBox();
      }));
      final product = ProductDetailsModel(colors: [
        ColorModel.fromJson({'name': 'One', 'code': '#111111'}),
        ColorModel.fromJson({'name': 'Two', 'code': '#222222'}),
      ], choiceOptions: const []);
      final sheet = ProductDetailsController(
          productDetailsServiceInterface: LooseProductDetailsService());
      for (final (color, at) in [('#222222', 1), (null, 0), ('#999999', 0)]) {
        sheet.initData(product, 1, somewhere, color: color);
        expect(sheet.variantIndex, at);
      }
      await leave(tester);
    });
  });
}
