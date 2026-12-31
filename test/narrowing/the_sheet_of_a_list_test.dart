import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/narrowing/found_products.dart';
import 'package:syriapharmacy/common/narrowing/further_questions.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/narrowing/narrowing_sheet.dart';
import 'package:syriapharmacy/common/narrowing/what_the_shop_offers.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/models/author_model.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import '../theme_v2/what_is_drawn.dart';
import '../theme_v2/worn.dart';

final CategoryModel _skin = CategoryModel.fromJson({
  'id': 1,
  'name': 'Skin care',
  'childes': [
    {'id': 11, 'name': 'Creams'},
    {'id': 12, 'name': 'Serums'},
  ],
});

final NarrowingOffer _offer = NarrowingOffer(
  hasKinds: true,
  lowest: 10,
  highest: 500,
  categories: [
    _skin,
    CategoryModel.fromJson(const {'id': 2, 'name': 'Hair care'}),
  ],
  brands: [
    BrandModel(id: 3, name: 'Aloe'),
    BrandModel(id: 4, name: 'Rosewell')
  ],
);

const Map<String, dynamic> _furtherTold = {
  'in_stock': true,
  'on_offer': true,
  'min_rating': [4, 3],
  'colors': [
    {'code': '#FF0066', 'name': 'Rose'},
    {'code': '#C2B280', 'name': 'Sand'},
  ],
  'attributes': [
    {
      'id': 7,
      'name': 'Size',
      'options': ['50 ml', '100 ml']
    },
  ],
};

class _Names extends SearchProductController {
  _Names(this.names) : super(searchProductServiceInterface: null);

  final List<AuthorModel> names;

  @override
  List<AuthorModel>? get authorsList => names;
}

String starsIn(String language, int least) =>
    words(language, 'from_so_many_stars').replaceFirst('%s', '$least');

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  void phone(WidgetTester tester, {double width = 390}) {
    tester.view.physicalSize = Size(width, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// [app] in a shop that knows its money, and the authors [names] of what it sells.
  Future<Widget> inAShop(Widget app,
          {List<AuthorModel> names = const []}) async =>
      MultiProvider(
        key: UniqueKey(),
        providers: [
          ...aShopOfFakes(
              DynamicThemeController(
                  dynamicThemeServiceInterface: FakeThemeService()),
              ThemeEngine.buildRegistry(),
              await SharedPreferences.getInstance()),
          ChangeNotifierProvider<SearchProductController>(
              create: (_) => _Names(names)),
          ChangeNotifierProvider(
              create: (_) =>
                  CategoryController(categoryServiceInterface: null)),
          ChangeNotifierProvider(
              create: (_) => BrandController(brandRepo: null)),
        ],
        child: app,
      );

  late Future<Narrowing?> answer;

  Future<void> openTheSheet(WidgetTester tester,
      {Narrowing now = const Narrowing(),
      String language = 'en',
      Brightness light = Brightness.light,
      double textScale = 1,
      NarrowingOffer? offer}) async {
    late BuildContext page;
    await tester.pumpWidget(await inAShop(
        wearing(lookOf(const {}, light), Builder(builder: (context) {
      page = context;
      return const SizedBox.expand();
    }), language: language, textScale: textScale)));
    answer = askForNarrowing(page, now: now, offer: (_) => offer ?? _offer);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what.first);
    await tester.pumpAndSettle();
    await tester.tap(what.first);
    await tester.pumpAndSettle();
  }

  for (final (language, light, width, textScale) in const [
    ('en', Brightness.light, 390.0, 1.0),
    ('ar', Brightness.dark, 360.0, 1.3),
  ]) {
    testWidgets(
        'what is chosen on the sheet is what the list is asked for, $language, '
        '${light.name}, $width, $textScale', (tester) async {
      phone(tester, width: width);
      String told(String key) => words(language, key);
      await openTheSheet(tester,
          language: language, light: light, textScale: textScale);
      expect(tester.takeException(), isNull);

      await choose(tester, find.text(told('order_cheapest_first')));
      await choose(tester, find.text('Skin care'));
      await choose(tester, find.text('Serums'));
      await choose(tester, find.text('Rosewell'));
      await tester.tap(find.text(told('show_results')));
      await tester.pumpAndSettle();

      final asked = (await answer)!;
      expect(asked.order, ProductOrder.cheapest);
      expect(asked.askedCategories, '[1,12]');
      expect(asked.askedBrands, '[4]');
      expect(asked.count, 3);
      await leave(tester);
    });
  }

  testWidgets(
      'everything is taken back with one touch, and nothing is asked '
      'for by one who goes away', (tester) async {
    phone(tester);
    final before = const Narrowing().inOrder(ProductOrder.newest);
    await openTheSheet(tester, now: before);
    await tester.tap(find.text(words('en', 'reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(words('en', 'show_results')));
    await tester.pumpAndSettle();
    expect((await answer)!.isNone, isTrue);

    await openTheSheet(tester, now: before);
    await tester.tapAt(const Offset(195, 10));
    await tester.pumpAndSettle();
    expect(await answer, isNull);
    await leave(tester);
  });

  testWidgets('what the products of the list answer to is asked as well',
      (tester) async {
    phone(tester, width: 360);
    await openTheSheet(tester,
        language: 'ar',
        textScale: 1.3,
        offer: _offer.asking(FurtherQuestions.fromJson(_furtherTold)));
    expect(tester.takeException(), isNull);
    expect(find.text('Size'), findsOneWidget);

    await choose(tester, find.text(words('ar', 'only_in_stock')));
    await choose(tester, find.text(starsIn('ar', 4)));
    await choose(tester, find.text('Rose'));
    await choose(tester, find.text('50 ml'));
    await choose(tester, find.text('100 ml'));
    await choose(tester, find.text('100 ml'));
    await tester.tap(find.text(words('ar', 'show_results')));
    await tester.pumpAndSettle();

    final asked = (await answer)!;
    expect(asked.askedFurther, {
      'in_stock': '1',
      'min_rating': '4',
      'color_ids': '["#FF0066"]',
      'attribute_options': '["7:50 ml"]',
    });
    expect(asked.count, 4);
    await leave(tester);
  });

  testWidgets('a shop that says nothing further is asked as before',
      (tester) async {
    phone(tester);
    await openTheSheet(tester);
    expect(find.text(words('en', 'only_in_stock')), findsNothing);
    expect(find.text(words('en', 'shade')), findsNothing);
    expect(const Narrowing().askedFurther, isEmpty);
    await leave(tester);
  });

  testWidgets('works that name nobody are chosen only beside those that do',
      (tester) async {
    Future<List<String?>> offered(List<AuthorModel> names) async {
      late NarrowingOffer offer;
      await tester.pumpWidget(await inAShop(
          wearing(lookOf(), Builder(builder: (context) {
            offer = whatTheShopOffers(context);
            return const SizedBox.expand();
          }), language: 'ar'),
          names: names));
      return [for (final author in offer.authors) author.name];
    }

    final nobody = AuthorModel(id: 0, name: 'Unknown');
    expect(await offered([nobody]), isEmpty);
    expect(await offered([AuthorModel(id: 5, name: 'Noor'), nobody]),
        ['Noor', words('ar', 'unknown')]);
    await leave(tester);
  });

  testWidgets('a list says what it is of once its page has scrolled away',
      (tester) async {
    phone(tester);
    final scrolling = ScrollController();
    addTearDown(scrolling.dispose);
    final found = NarrowedProducts((_, __, ___) async => ProductModel.fromJson({
          'total_size': 4,
          'limit': 20,
          'offset': 1,
          'products': [
            for (var id = 1; id < 5; id++) {'id': id, 'name': 'Product $id'}
          ],
        }));
    addTearDown(found.dispose);
    unawaited(found.askFor());
    await tester.pumpWidget(wearing(
      lookOf(),
      CustomScrollView(controller: scrolling, slivers: [
        const SliverAppBar(pinned: true),
        const SliverToBoxAdapter(child: SizedBox(height: 200)),
        FoundProducts(
          found: found,
          scrolling: scrolling,
          offer: (_) => _offer,
          nothing: const SizedBox.shrink(),
          name: 'Skin care',
          list: (products) => SliverList.list(children: [
            for (final _ in products) const SizedBox(height: 600),
          ]),
        ),
      ]),
    ));
    await tester.pumpAndSettle();
    expect(find.text('4 items'), findsOneWidget);
    expect(find.text('Skin care'), findsNothing);

    scrolling.jumpTo(500);
    await tester.pumpAndSettle();
    expect(find.text('Skin care'), findsOneWidget);
    expect(find.text('4 items'), findsOneWidget);
    await leave(tester);
  });
}
