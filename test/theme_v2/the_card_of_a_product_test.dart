import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_card_photos.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_heart.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_shade_picker.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/product_signs.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// A shop whose merchant wrote [signs] for the cards.
class _AShopWithSigns extends FakeThemeService {
  _AShopWithSigns(this.signs);

  final List<Map<String, dynamic>> signs;

  @override
  Future<ThemeRevision> getRevision() async => const ThemeRevision(
      revision: 1, checksum: 'c', schemaVersion: 1, engineVersion: 1);

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload(
          {String page = 'home', String? knownChecksum}) async =>
      ApiResponseModel.withSuccess(ThemePayload.fromJson({
        'page': page,
        'revision': 1,
        'checksum': page,
        'schema_version': 1,
        'engine_version': 1,
        'sections': [
          if (page == 'header')
            {
              'id': 1,
              'uuid': 'signs',
              'type': 'product_signs',
              'settings': <String, dynamic>{},
              'blocks': [
                for (final (index, sign) in signs.indexed)
                  {'id': index, 'type': 'product_sign', 'settings': sign},
              ],
            }
          else
            {
              'id': 2,
              'uuid': 's',
              'type': 'spacer',
              'settings': {'height': 9}
            },
        ],
      }));
}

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
          'key': 'front.jpg',
          'path': 'http://shop.test/front.jpg',
          'status': 200
        },
        'images_full_url': [
          for (final (name, status) in [
            ('front', 200),
            ('side', 200),
            ('lost', 404),
            ('back', 200)
          ])
            {
              'key': '$name.jpg',
              'path': 'http://shop.test/$name.jpg',
              'status': status
            },
        ],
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
      {String language = 'en', DynamicThemeController? theme}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: aShopOfFakes(
          theme ??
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
  String photo(WidgetTester tester) => tester
      .widget<CustomImageWidget>(find.byType(CustomImageWidget).first)
      .image;

  group('what the merchant wrote for a product', () {
    String day(int from) =>
        DateTime.now().add(Duration(days: from)).toIso8601String();
    Future<DynamicThemeController> aShopThatSays(
        List<Map<String, dynamic>> signs) async {
      final theme = DynamicThemeController(
          dynamicThemeServiceInterface: _AShopWithSigns(signs));
      await theme.sync();
      return theme;
    }

    final product = {
      ...aProduct(),
      'brand_id': 7,
      'category_ids': [
        {'id': '3', 'position': 1},
        {'id': 31, 'position': 2},
      ],
    };

    for (final language in ['ar', 'en']) {
      testWidgets('is on its card and opens what it means, in $language',
          (tester) async {
        final theme = await aShopThatSays([
          {'text': 'For another', 'product_ids': '11,2'},
          {'text': 'Over', 'product_ids': '1', 'ends_on': day(-1)},
          {'text': 'Not yet', 'product_ids': '1', 'starts_on': day(1)},
          {'text': 'For nothing'},
          {
            'text': 'A bag with two',
            'category_ids': '9,31',
            'tone': 'accent',
            'starts_on': day(-1),
            'ends_on': day(1),
            'image': 'https://pictures.test/bag.png',
            'image_alt': 'The bag',
            'body': 'While it lasts',
            'link': '/products',
            'action': {
              'type': 'product',
              'id': 3,
              'slug': 'serum',
              'url': 'https://shop.test/product/serum',
            },
            'button_text': 'See the bag',
          },
          {'text': 'Of the house', 'brand_ids': '7'},
          {'text': 'A third', 'product_ids': '1'},
        ]);
        await page(tester, const {}, card(product),
            language: language, theme: theme);

        for (final absent in [
          'For another', 'Over', 'Not yet', 'For nothing', 'A third' //
        ]) {
          expect(find.text(absent), findsNothing);
        }
        expect(find.text('Of the house'), findsOneWidget);
        final colours = [
          for (final text in ['A bag with two', 'Of the house'])
            (tester
                    .widget<Container>(find
                        .ancestor(
                            of: find.text(text),
                            matching: find.byType(Container))
                        .first)
                    .decoration! as BoxDecoration)
                .color
        ];
        expect(colours.toSet(), hasLength(2));

        final button = find.byType(ProductSigns);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
        await tester.tap(find.text('A bag with two'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('While it lasts'), findsOneWidget);
        expect(find.text('See the bag'), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('The bag')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await leave(tester);
      });
    }

    testWidgets('leaves the heart its room and says as well what is gone',
        (tester) async {
      final theme = await aShopThatSays([
        {'text': 'A gift with every order', 'product_ids': '1'},
      ]);
      for (final language in ['ar', 'en']) {
        await page(tester, const {}, card({...product, 'current_stock': 0}),
            language: language, theme: theme);
        final heart = tester.getRect(find.byType(LavkooHeart));
        final gone = getTranslated(
            'out_of_stock', tester.element(find.byType(LavkooHeart)))!;
        for (final words in ['A gift with every order', gone]) {
          expect(find.text(words), findsOneWidget, reason: '$language $words');
          expect(tester.getRect(find.text(words)).overlaps(heart), isFalse,
              reason: '$language $words');
        }
        await leave(tester);
      }
    });

    testWidgets('is one word on a narrow photograph, and all of it in the key',
        (tester) async {
      final theme = await aShopThatSays([
        {'text': 'Of the house', 'product_ids': '1'},
        {'text': 'Without scent', 'product_ids': '1'},
      ]);
      Widget wide(double width) => Center(
          child: SizedBox(
              width: width,
              height: 240,
              child: ProductPhoto(Product.fromJson(product),
                  photo: GlobalKey(), place: 'test')));

      await page(tester, const {}, wide(240), theme: theme);
      expect(find.text('Without scent'), findsOneWidget);
      await leave(tester);

      await page(tester, const {}, wide(150), theme: theme);
      expect(find.text('Of the house'), findsOneWidget);
      expect(find.text('Without scent'), findsNothing);
      await tester.tap(find.text('Of the house'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Without scent'), findsWidgets);
      await leave(tester);
    });

    testWidgets('is nothing where nothing was written', (tester) async {
      await page(tester, const {}, card(product));
      expect(find.byType(ProductSigns), findsNothing);
      await leave(tester);
    });
  });

  group('the pictures of a product', () {
    List<String> drawn(WidgetTester tester) => [
          for (final image in tester
              .widgetList<CustomImageWidget>(find.byType(CustomImageWidget)))
            image.image.split('/').last
        ];

    for (final (language, pull) in [('en', -150.0), ('ar', 150.0)]) {
      testWidgets('are swiped inside its card in $language, each when asked',
          (tester) async {
        await page(tester, {'card_pictures': 'swipe'}, card(aProduct()),
            language: language);
        expect(drawn(tester), ['front.jpg'],
            reason: 'the second is not fetched before a finger pulls it in');

        await tester.drag(find.byType(LavkooCardPhotos), Offset(pull, 0));
        await tester.pumpAndSettle();
        expect(drawn(tester), ['side.jpg']);

        await tester.drag(find.byType(LavkooCardPhotos), Offset(pull, 0));
        await tester.pumpAndSettle();
        expect(drawn(tester), ['back.jpg'],
            reason: 'one that is not there is left out');
        expect(tester.takeException(), isNull);
        await leave(tester);
      });
    }

    testWidgets('leave the finger to the page and to a row that is swiped',
        (tester) async {
      final across = ScrollController(), down = ScrollController();
      final cards = [
        for (var at = 0; at < 4; at++)
          SizedBox(
              width: 172,
              height: 380,
              child: ProductWidget(productModel: Product.fromJson(aProduct())))
      ];
      await page(
          tester,
          {'card_pictures': 'swipe'},
          SingleChildScrollView(
            controller: down,
            child: Column(children: [
              cards.first,
              SingleChildScrollView(
                  controller: across,
                  scrollDirection: Axis.horizontal,
                  child: Row(children: cards)),
              const SizedBox(height: 900),
            ]),
          ));
      expect(find.byType(PageView), findsOneWidget);
      await tester.drag(
          find.byType(LavkooCardPhotos).at(1), const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(across.offset, greaterThan(60));
      expect(drawn(tester).toSet(), {'front.jpg'});

      await tester.drag(
          find.byType(LavkooCardPhotos).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(down.offset, greaterThan(60));
      await leave(tester);
    });

    testWidgets('are one, until the look says otherwise', (tester) async {
      await page(tester, const {}, card(aProduct()));
      expect(find.byType(PageView), findsNothing);
      await leave(tester);
    });
  });

  testWidgets('a card of what is gone asks to be told, where the look lets it',
      (tester) async {
    for (final (look, stock, asks) in [
      ({'sold_out': 'tell_me'}, 0, true),
      ({'sold_out': 'tell_me'}, 9, false),
      (<String, dynamic>{}, 0, false),
    ]) {
      await page(tester, look, card(aProduct(stock: stock)));
      expect(find.text('Tell me when it is back'),
          asks ? findsOneWidget : findsNothing);
      expect(find.byTooltip('Add to cart'),
          stock > 0 ? findsOneWidget : findsNothing);
      expect(
          find.text('Out of stock'), stock > 0 ? findsNothing : findsOneWidget,
          reason: 'the sign on the photo stays');
      await leave(tester);
    }

    await page(tester, {'sold_out': 'tell_me'}, card(aProduct(stock: 0)));
    await tester.tap(find.text('Tell me when it is back'));
    await tester.pump();
    expect(find.text('Product not found'), findsOneWidget,
        reason: 'it goes the way of the sheet that already asks for it');
    await tester.pump(const Duration(seconds: 1));
    await leave(tester);
  });

  group('shades that are picked on the card', () {
    testWidgets('are three and how many more, and each shows its own photo',
        (tester) async {
      await page(tester, {'shades': 'pick', 'card_pictures': 'swipe'},
          card(aProduct(shades: 6)));
      await tester.drag(find.byType(LavkooCardPhotos), const Offset(-150, 0));
      await tester.pumpAndSettle();
      expect(photo(tester), 'http://shop.test/side.jpg');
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

    testWidgets('take no room in a row where none of the products has any',
        (tester) async {
      final look = lookOf({
        'components': {'shades': 'pick'}
      });
      late double withShades, without;
      Widget measured(bool hasShades, void Function(double) keep) =>
          LavkooLevelCards(
            hasShades: hasShades,
            child: Builder(builder: (context) {
              keep(LavkooProductCard.heightOf(context, look, 180));
              return const SizedBox();
            }),
          );
      await page(
          tester,
          const {},
          Column(children: [
            measured(true, (height) => withShades = height),
            measured(false, (height) => without = height),
          ]));
      expect(withShades - without, LavkooShadePicker.height);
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
