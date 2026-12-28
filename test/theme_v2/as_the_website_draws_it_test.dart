import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/contact_us/controllers/contact_us_controller.dart';
import 'package:syriapharmacy/features/contact_us/screens/contact_us_screen.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/banner_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/experience_page_screen.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/running_strip.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/scene_stage.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart'
    hide Brand;

import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// A shop that remembers what it was asked for, and sends one page where it has one.
class _Shop extends FakeThemeService {
  _Shop([this.page]);

  final Map<String, dynamic>? page;
  final List<String> asked = [];

  @override
  Future<ApiResponseModel> getSectionData(SectionSource source) {
    asked.add('${source.requestPath}');
    return super.getSectionData(source);
  }

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload(
          {String page = 'home', String? knownChecksum}) async =>
      ApiResponseModel.withSuccess(
          this.page == null ? null : ThemePayload.fromJson(this.page!));
}

class _SignedIn extends LooseAuthService {
  @override
  bool isLoggedIn() => true;
}

class _Brands extends ChangeNotifier implements BrandController {
  @override
  Brand? brandModel = Brand(brands: [BrandModel(id: 5, name: 'Lavkoo Care')]);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Letters extends ChangeNotifier implements ContactUsController {
  @override
  bool get isLoading => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Draws one thing in place of every section.
class _OnlyThis extends SectionRendererRegistry {
  _OnlyThis(this.child);

  final Widget child;

  @override
  Widget? render(BuildContext context, ThemeSectionSchema section) => child;
}

/// How the strip of coupons looks as the server sends it with the page.
Map<String, dynamic> _coupons([List<Map<String, dynamic>>? sent]) => {
      ...aSection('coupon_strip', settings: {
        'coupons': sent ??
            [
              {
                'id': 1,
                'title': 'Test coupon',
                'code': 'TENOFF',
                'coupon_type': 'discount_on_purchase',
                'discount_type': 'percentage',
                'discount': 10,
                'min_purchase': 100,
                'max_discount': 50,
                'expire_date': '2027-01-14',
              },
              {
                'id': 2,
                'title': 'Home for nothing',
                'code': 'SHIPFREE',
                'coupon_type': 'free_delivery',
                'discount_type': 'percentage',
                'discount': 0,
                'min_purchase': 0,
                'expire_date': null,
              },
            ],
      }),
      'source': {'kind': 'inline'},
    };

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Finder inSection(Finder what) =>
      find.descendant(of: find.byType(SectionBoundary), matching: what);
  Rect placeOf(WidgetTester tester, String words) =>
      tester.getRect(find.text(words).first);
  double widthOf(WidgetTester tester, String words) =>
      tester.getSize(find.text(words).first).width;

  Future<_Shop> page(WidgetTester tester, Widget child,
      {_Shop? shop,
      String language = 'en',
      AuthController? customer,
      Size screen = const Size(390, 844)}) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final asked = shop ?? _Shop();
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(dynamicThemeServiceInterface: asked),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        if (customer != null)
          ChangeNotifierProvider<AuthController>.value(value: customer),
        ChangeNotifierProvider<BrandController>(create: (_) => _Brands()),
        ChangeNotifierProvider<ContactUsController>(create: (_) => _Letters()),
      ],
      child: wearing(lookOf(), child, language: language),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return asked;
  }

  Widget only(Map<String, dynamic> section) => SingleChildScrollView(
        child: SectionBoundary(
            section: ThemeSectionSchema.fromJson(section),
            registry: ThemeEngine.buildRegistry()),
      );

  group('a page of its own', () {
    Map<String, dynamic> sent(Object? title) => {
          'page': 'skin-care',
          'title': title,
          'revision': 1,
          'sections': [
            aSection('section_heading',
                settings: {'title': 'Written on the page'}),
          ],
        };
    Finder inBar(String words) => find.descendant(
        of: find.byType(SliverPersistentHeader), matching: find.text(words));

    testWidgets(
        'is called what its merchant called it, and never by its address',
        (tester) async {
      await page(tester, const ExperiencePageScreen(slug: 'skin-care'),
          shop: _Shop(sent('العناية بالبشرة')));
      expect(inBar('العناية بالبشرة'), findsOneWidget);
      await leave(tester);

      // A shop of before sends no title.
      await page(tester, const ExperiencePageScreen(slug: 'skin-care'),
          shop: _Shop(sent(null)));
      expect(inBar('skin care'), findsNothing);
      expect(inBar('Written on the page'), findsOneWidget);
      await leave(tester);
    });
  });

  group('coupons', () {
    testWidgets('come with the page for whoever looks, and are not asked for',
        (tester) async {
      final shop = await page(tester, only(_coupons()), language: 'ar');

      for (final words in [
        '10%',
        'Test coupon',
        'TENOFF',
        'توصيل مجاني',
        'SHIPFREE'
      ]) {
        expect(find.text(words), findsOneWidget, reason: words);
      }
      expect(find.textContaining('الحد الأدنى للشراء'), findsOneWidget);
      // The month in the customer's language, in the digits the app writes.
      expect(find.textContaining('14 يناير 2027'), findsOneWidget);
      expect(shop.asked, isEmpty);
      expect(placeOf(tester, 'TENOFF').top, placeOf(tester, 'SHIPFREE').top);
      await leave(tester);
    });

    testWidgets(
        'of a shop of before are the customer’s own, and nothing to a guest',
        (tester) async {
      final section = {
        ...aSection('coupon_strip', settings: {'title': 'Yours'}),
        'source': {'kind': 'none'},
      };
      final guest = await page(tester, only(section));
      expect(guest.asked, isEmpty);
      expect(find.text('Yours'), findsNothing);
      await leave(tester);

      final customer = await page(tester, only(section),
          customer: AuthController(authServiceInterface: _SignedIn()));
      expect(customer.asked.single, contains('/api/v1/coupon/list'));
      expect(find.text('SAVE10'), findsOneWidget);
      expect(find.text('Yours'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('that are none take no room, their heading neither',
        (tester) async {
      await page(tester, only(_coupons(const [])));
      expect(tester.getSize(find.byType(SectionBoundary)).height, 0);
      await leave(tester);
    });

    testWidgets('stand with large letters on a narrow phone', (tester) async {
      await draw(tester, _coupons(),
          screen: const Size(320, 700), textScale: 2);
      expect(tester.takeException(), isNull);
      expect(placeOf(tester, 'SHIPFREE').top,
          greaterThan(placeOf(tester, 'TENOFF').bottom));
      await leave(tester);
    });
  });

  group('a heading and its link', () {
    for (final (language, title, link) in [
      ('ar', 'علامات مختارة', 'جميع العلامات التجارية'),
      ('en', 'Chosen brands', 'All brands'),
    ]) {
      testWidgets('stand under each other where both have no room ($language)',
          (tester) async {
        final section =
            aSection('brand_slider', settings: {'title': title, 'eyebrow': ''});
        await draw(tester, section,
            screen: const Size(320, 700), textScale: 1.5, language: language);
        expect(tester.takeException(), isNull);

        final words = tester
            .renderObject<RenderParagraph>(find.descendant(
                of: find.text(title), matching: find.byType(RichText)))
            .getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: title.length));
        expect(words.map((box) => box.top.round()).toSet().length,
            lessThanOrEqualTo(1),
            reason: 'its words are on one line');
        final drawn = [placeOf(tester, title), placeOf(tester, link)];
        expect(drawn.first.overlaps(drawn.last), isFalse);
        for (final place in drawn) {
          expect(place.left, greaterThanOrEqualTo(0));
          expect(place.right, lessThanOrEqualTo(320));
        }
        await leave(tester);

        // And beside each other where they have it.
        await draw(tester, section,
            screen: const Size(430, 700), language: language);
        expect(
            (placeOf(tester, title).center.dy - placeOf(tester, link).center.dy)
                .abs(),
            lessThan(12));
        await leave(tester);
      });
    }

    testWidgets('has a line of the brand under it where the website draws one',
        (tester) async {
      Finder line() => inSection(find.byWidgetPredicate((widget) =>
          widget is Container &&
          widget.constraints ==
              const BoxConstraints.tightFor(width: 64, height: 3)));

      await draw(
          tester, aSection('testimonials', settings: {'title': 'Heard'}));
      expect(line(), findsOneWidget);
      expect(placeOf(tester, 'Heard').center.dx, closeTo(180, 1));
      await leave(tester);

      await draw(tester,
          aSection('product_slider', settings: {'title': 'Best sellers'}));
      expect(line(), findsNothing);
      await leave(tester);
    });
  });

  group('tiles', () {
    testWidgets(
        'of what interests stand two across, their words on the picture',
        (tester) async {
      await draw(
          tester,
          aSection('interest_tiles',
              settings: {'columns': 4, 'height': 240, 'style': 'grid'}),
          screen: const Size(390, 844));
      final tiles = [
        for (final tile in inSection(find.byType(PictureTile)).evaluate())
          tester.getRect(find.byWidget(tile.widget)),
      ];
      expect(tiles.length, 3);
      expect(tiles.first.height, 240);
      expect(tiles[1].top, tiles.first.top);
      expect(tiles[2].top, greaterThan(tiles.first.bottom));
      expect(
          tiles.first.contains(placeOf(tester, 'The title 1').center), isTrue);
      await leave(tester);
    });

    testWidgets('of a price without a picture wear the colour of the brand',
        (tester) async {
      final section = aSection('price_tiles', ofBlock: {'image': null});
      await draw(tester, section, screen: const Size(390, 844));
      final name = inSection(find.byType(Text))
          .evaluate()
          .map((e) => e.widget)
          .cast<Text>()
          .firstWhere(
              (text) => text.style?.color == lookOf().palette.onPrimary);
      final tile = find
          .ancestor(of: find.byWidget(name), matching: find.byType(ClipRRect))
          .first;
      expect(tester.getSize(tile).height, greaterThanOrEqualTo(118));
      final ground = tester.widget<DecoratedBox>(
          find.descendant(of: tile, matching: find.byType(DecoratedBox)).first);
      final colours =
          ((ground.decoration as BoxDecoration).gradient! as LinearGradient)
              .colors;
      expect(colours, contains(lookOf().palette.primary));
      await leave(tester);
    });

    testWidgets('of brands stand two across, however many a wide page has',
        (tester) async {
      await draw(tester,
          aSection('brand_slider', settings: {'style': 'grid', 'columns': 6}),
          screen: const Size(390, 844));
      expect(placeOf(tester, 'Brand 1').top, placeOf(tester, 'Brand 2').top);
      expect(placeOf(tester, 'Brand 3').top,
          greaterThan(placeOf(tester, 'Brand 1').bottom));
      await leave(tester);
    });

    testWidgets('of numbers stand two across under a heading in the middle',
        (tester) async {
      await draw(tester, aSection('stats_bar', settings: {'title': 'Today'}),
          screen: const Size(390, 844));
      final numbers = [
        for (final number in find.text('1200+').evaluate())
          tester.getCenter(find.byWidget(number.widget)),
      ];
      expect(placeOf(tester, 'Today').center.dx, closeTo(195, 1));
      expect(find.byType(ListView), findsNothing);
      expect(numbers.length, lessThanOrEqualTo(3));
      await leave(tester);
    });
  });

  testWidgets('the marks of brands run past, two of each at the least',
      (tester) async {
    await draw(
        tester, aSection('brand_slider', settings: {'style': 'marquee'}));
    expect(inSection(find.byType(RunningStrip)), findsOneWidget);
    await leave(tester);

    // Whoever asked for less movement swipes them, and hears every name.
    await draw(tester, aSection('brand_slider', settings: {'style': 'marquee'}),
        isReduced: true);
    expect(tester.takeException(), isNull);
    await leave(tester);
  });

  testWidgets('a strip of the page is as high as its merchant made it',
      (tester) async {
    Future<double> heightWith(Map<String, dynamic> settings) async {
      await draw(tester, aSection('banner_strip', settings: settings),
          screen: const Size(390, 844));
      final height =
          tester.getSize(inSection(find.byType(PictureTile)).first).height;
      await leave(tester);
      return height;
    }

    expect(await heightWith({'height': 420, 'height_mobile': null}), 420);
    expect(await heightWith({'height': 420, 'height_mobile': 300}), 300);
    // A wide page's height would push everything else off a phone.
    expect(await heightWith({'height': 900, 'height_mobile': null}), 468);
  });

  testWidgets('questions are introduced by a panel, its button in it',
      (tester) async {
    await draw(
        tester,
        aSection('faq', settings: {
          'title': '',
          'eyebrow': '',
          'subtitle': '',
          'button_text': 'Ask us',
        }),
        language: 'ar',
        screen: const Size(390, 844));

    final panel = tester.getRect(find
        .ancestor(
            of: find.text('الأسئلة الشائعة'), matching: find.byType(SceneStage))
        .first);
    expect(panel.contains(placeOf(tester, 'مركز المساعدة').center), isTrue);
    expect(panel.contains(placeOf(tester, 'Ask us').center), isTrue);
    expect(placeOf(tester, 'Question 1').top, greaterThan(panel.bottom));
    // The first of them is open, the others wait for a tap.
    expect(find.text('Answer 1').hitTestable(), findsOneWidget);
    expect(find.text('Answer 2').hitTestable(), findsNothing);
    await leave(tester);
  });

  testWidgets('a category’s banner stands above its heading, words on its foot',
      (tester) async {
    await draw(tester,
        aSection('category_showcase', settings: {'title': 'For your skin'}),
        screen: const Size(390, 844));
    final picture = tester.getRect(inSection(find.byWidgetPredicate((widget) =>
        widget is CachedNetworkImage &&
        widget.imageUrl == 'https://pictures.test/category.png')).first);

    expect(placeOf(tester, 'Skin').center.dy,
        inInclusiveRange(picture.top, picture.bottom));
    expect(placeOf(tester, 'For your skin').top, greaterThan(picture.bottom));
    expect(placeOf(tester, 'Serums').top,
        greaterThan(placeOf(tester, 'For your skin').bottom));
    await leave(tester);
  });

  group('a deal', () {
    Map<String, dynamic> running(Map<String, dynamic> settings) => {
          ...aSection('flash_deal', settings: settings),
          'source': {
            'kind': 'api',
            'endpoint': '/api/v1/products/theme-shelf',
            'params': {'source': 'flash_deal', 'source_id': 3, 'limit': 10},
            'deal_ends_at': '2040-01-01T00:00:00+03:00',
            'title': 'Three days of night cream',
          },
        };

    testWidgets(
        'is called by its own name where its section has none, and read from its shelf',
        (tester) async {
      final shop = await page(tester, only(running({'title': ''})));
      expect(find.text('Three days of night cream'), findsOneWidget);
      expect(shop.asked.single,
          contains('theme-shelf?source=flash_deal&source_id=3'));
      await leave(tester);

      await page(tester, only(running({'title': 'Tonight'})));
      expect(find.text('Tonight'), findsOneWidget);
      expect(find.text('Three days of night cream'), findsNothing);
      await leave(tester);
    });

    testWidgets('says of its clock that it runs until the end', (tester) async {
      await page(tester, only(running({'title': 'Tonight'})));
      expect(find.bySemanticsLabel(RegExp('^Ends in')), findsOneWidget);
      await leave(tester);
    });
  });

  group('a card of a product', () {
    Map<String, dynamic> aProduct([Map<String, dynamic> more = const {}]) => {
          'id': 1,
          'name': 'Face serum',
          'slug': 'serum',
          'unit_price': 56,
          'discount': 0,
          'discount_type': 'flat',
          'current_stock': 9,
          'min_qty': 1,
          'reviews_count': 4,
          'created_at': DateTime.now().toIso8601String(),
          ...more,
        };
    Widget card([Map<String, dynamic> more = const {}]) => SizedBox(
        width: 180,
        height: 330,
        child: ProductWidget(productModel: Product.fromJson(aProduct(more))));
    Map<String, dynamic> review(int stars) => {
          'id': stars,
          'comment': 'Good',
          'rating': stars,
          'status': 1,
          'customer_id': 2,
          'product_id': 1,
          'attachment_full_url': const [],
        };

    for (final (what, more, said) in [
      (
        'the average sent with it',
        {
          'rating': [
            {'average': '3.250000000000', 'product_id': 1}
          ]
        },
        '3.3 (4)'
      ),
      ('an average sent by itself', {'reviews_avg_rating': 3.25}, '3.3 (4)'),
      (
        'all its reviews',
        {
          'reviews': [review(5), review(1), review(3), review(5)]
        },
        '3.5 (4)'
      ),
    ]) {
      testWidgets('tells $what', (tester) async {
        await page(tester, card(more));
        expect(find.text(said), findsOneWidget);
        expect(find.byIcon(Icons.star_rounded), findsOneWidget);
        await leave(tester);
      });
    }

    testWidgets('has no star where the shop did not say, and never 0.0',
        (tester) async {
      for (final more in [
        const <String, dynamic>{},
        {'rating': const []},
        // Some of them only: their average is not the product's.
        {
          'reviews': [review(5)]
        },
      ]) {
        await page(tester, card(more));
        expect(find.byIcon(Icons.star_rounded), findsNothing);
        expect(find.textContaining('0.0'), findsNothing);
        await leave(tester);
      }
    });

    testWidgets(
        'says that it is new on the app’s own screens, and not in a section',
        (tester) async {
      await page(tester, card());
      expect(find.text('New'), findsOneWidget);
      await leave(tester);

      await page(
          tester,
          SectionBoundary(
              section: ThemeSectionSchema.fromJson(aSection('rich_text')),
              registry: _OnlyThis(card())));
      expect(find.text('Face serum'), findsOneWidget);
      expect(find.text('New'), findsNothing);
      await leave(tester);

      await page(
          tester,
          SectionBoundary(
              section: ThemeSectionSchema.fromJson(aSection('rich_text')),
              registry: _OnlyThis(card({
                'discount': 15,
                'discount_type': 'percent',
              }))));
      expect(find.text('−15%'), findsOneWidget);
      await leave(tester);
    });
  });

  group('the shades on a card', () {
    Widget card(String shades, int colours,
            {int stock = 9, String language = 'en'}) =>
        wearing(
          lookOf({
            'components': {'shades': shades}
          }),
          language: language,
          Center(
            child: SizedBox(
              width: 180,
              height: 330,
              child: ProductWidget(
                productModel: Product.fromJson({
                  'id': 1,
                  'name': 'Lip colour',
                  'slug': 'lip',
                  'product_type': 'physical',
                  'unit_price': 56,
                  'discount': 0,
                  'discount_type': 'flat',
                  'current_stock': stock,
                  'min_qty': 1,
                  'colors_formatted': [
                    for (var at = 0; at < colours; at++)
                      {
                        'name': 'Shade $at',
                        'code': '#${(0x7A1F2B + at * 512).toRadixString(16)}'
                      },
                  ],
                }),
              ),
            ),
          ),
        );
    Finder dots() => find.byWidgetPredicate((widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration! as BoxDecoration).shape == BoxShape.circle &&
        (widget.decoration! as BoxDecoration).border != null &&
        widget.constraints?.maxWidth == 14);

    testWidgets('are counted, drawn or left out, as the look says',
        (tester) async {
      await page(tester, card('count', 12));
      expect(find.text('Shades: 12'), findsOneWidget);
      expect(dots(), findsNothing);
      await leave(tester);

      await page(tester, card('dots', 12));
      expect(find.text('Shades: 12'), findsNothing);
      expect(dots(), findsNWidgets(4));
      expect(find.text('+8'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Shades: 12')), findsOneWidget);
      await leave(tester);

      await page(tester, card('none', 12));
      expect(find.textContaining('Shades'), findsNothing);
      expect(dots(), findsNothing);
      await leave(tester);
    });

    testWidgets('are said only where there is something to choose from',
        (tester) async {
      for (final nothing in [
        card('count', 0),
        card('count', 1),
        card('count', 6, stock: 0),
      ]) {
        await page(tester, nothing);
        expect(find.text('Lip colour'), findsOneWidget);
        expect(find.textContaining('Shades'), findsNothing);
        await leave(tester);
      }
    });
  });

  test('a shop that never set its maintenance opens', () {
    final config = MaintenanceMode.fromJson(const {
      'maintenance_status': 0,
      'selected_maintenance_system': [],
      'maintenance_messages': [],
      'maintenance_type_and_duration': [],
    });
    expect(config.maintenanceStatus, 0);
    expect(config.selectedMaintenanceSystem, isNull);
  });

  testWidgets(
      'the deal of the day is called by its own name, or by its product',
      (tester) async {
    for (final (title, called) in [
      ('Tonight only', 'Tonight only'),
      (null, 'Deal of the day'),
    ]) {
      await page(
          tester,
          only({
            ...aSection('deal_of_the_day', settings: {'title': ''}),
            'source': {
              'kind': 'api',
              'endpoint': '/api/v1/dealsoftheday/deal-of-the-day',
              'params': const {},
              'title': title,
            },
          }));
      expect(find.text(called), findsWidgets);
      await leave(tester);
    }
  });

  testWidgets('a card names the brand its product came with only by number',
      (tester) async {
    await page(
        tester,
        SizedBox(
          width: 180,
          height: 330,
          child: ProductWidget(
            productModel: Product.fromJson({
              'id': 1,
              'name': 'Face serum',
              'slug': 'serum',
              'brand_id': 5,
              'unit_price': 56,
              'discount': 0,
              'discount_type': 'flat',
              'current_stock': 9,
              'min_qty': 1,
            }),
          ),
        ));
    expect(find.textContaining('Lavkoo Care'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a button is as wide as its words, unless it is to fill the row',
      (tester) async {
    Future<double> widthOfThe(String arrangement) async {
      await draw(tester,
          aSection('button_group', settings: {'arrangement': arrangement}),
          screen: const Size(390, 844));
      final width =
          tester.getSize(inSection(find.byType(LavkooButton)).first).width;
      await leave(tester);
      return width;
    }

    expect(await widthOfThe('row'), lessThan(240));
    expect(await widthOfThe('fill'), greaterThan(300));
  });

  testWidgets('a step without a picture has its number where its words begin',
      (tester) async {
    await draw(
        tester,
        aSection('routine',
            settings: {'style': 'cards'}, ofBlock: {'image': null}),
        language: 'ar');
    expect(placeOf(tester, '1').right,
        closeTo(placeOf(tester, 'The title 1').right, 40));
    expect(widthOf(tester, '1'), lessThan(30));
    await leave(tester);
  });

  testWidgets('the contacts of a shop that named no country open',
      (tester) async {
    await page(tester, const ContactUsScreen());
    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsWidgets);
    await leave(tester);
  });
}
