import 'package:dio/dio.dart' show Headers, ResponseBody;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_tabs.dart';
import 'package:syriapharmacy/di_container.dart' show sl;
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/screens/cart_screen.dart';
import 'package:syriapharmacy/features/checkout/screens/checkout_screen.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/small_shops.dart';
import 'package:syriapharmacy/features/identities/screens/identity_screen.dart';
import 'package:syriapharmacy/features/identities/screens/small_shop_screen.dart';
import 'package:syriapharmacy/features/identities/widgets/small_shop_basket.dart';
import 'package:syriapharmacy/features/identities/widgets/way_back_to_the_small_shop.dart';
import 'package:syriapharmacy/features/product_details/screens/product_details_screen.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';
import 'support/a_small_shop.dart';
import 'the_apps_letters.dart';
import 'the_whole_app.dart';
import 'theme_v2/what_is_drawn.dart' show PicturesOnTheirWay;
import 'theme_v2/worn.dart';

/// A small shop of somebody in the app: the products, the basket and the checkout are those of the app, in the colours of that shop while the
/// customer is in it, and nothing of it is there while it is closed.
void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => IdentityShop.hear(const {
        'kinds': [
          {'kind': 'influencers', 'title': 'Known faces'}
        ]
      }));
  tearDown(() => IdentityShop.hear(null));

  Future<TheWholeApp> open(
    WidgetTester tester, {
    String at = theSmallShop,
    Map<String, dynamic>? storefront = anOpenOne,
    bool sellsAll = false,
    int inTheBasket = 1,
    String language = 'en',
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool isReduced = false,
    Size size = const Size(390, 2400),
    void Function(AShopOnTheNetwork shop)? answering,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TheWholeApp.of(tester,
        config: shopConfig()..companyName = 'Lavkoo');
    app.shop.answers.addAll(
        aSmallShop(storefront, sellsAll: sellsAll, inTheBasket: inTheBasket));
    answering?.call(app.shop);

    RouterHelper.goRoutes.go(at);
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: [
        ...app.providers,
        ChangeNotifierProvider(create: (_) => sl<ReviewController>()),
        ChangeNotifierProvider(create: (_) => sl<StorefrontController>()),
      ],
      child: MaterialApp.router(
        routerConfig: RouterHelper.goRoutes,
        theme: signatureTheme(lookOf(const {}, brightness),
            languageCode: language),
        locale: Locale(language),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: appLocalizations,
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              disableAnimations: isReduced,
              textScaler: TextScaler.linear(textScale)),
          child: page!,
        ),
      ),
    ));
    await TheWholeApp.letItRun(tester);
    if (inTheBasket > 0) {
      await tester.runAsync(() => app
          .held<CartController>()
          .getCartData(tester.element(find.byType(Navigator).first)));
    }
    await app.letItFinish(tester);
    return app;
  }

  Color primaryOf(WidgetTester tester, Finder what) =>
      LavkooLook.of(tester.element(what)).palette.primary;

  group('while it is closed', () {
    for (final storefront in <Map<String, dynamic>?>[
      null,
      const {'is_open': false},
      const {},
    ]) {
      testWidgets('($storefront) the app is as it was', (tester) async {
        final app = await open(tester, at: thePage, storefront: storefront);
        expect(find.byType(IdentityScreen), findsOneWidget);
        expect(find.textContaining('The shop of'), findsNothing);
        expect(SmallShops.wayBack, isNull);

        await tester.tap(find.byType(ProductWidget).first, warnIfMissed: false);
        await app.letItFinish(tester);
        expect(
            tester.widget<ProductDetails>(find.byType(ProductDetails)).inside,
            isNull);
        expect(find.byType(WayBackFromAProduct), findsNothing);
      });
    }

    testWidgets('an address of it says so, and leads to the person',
        (tester) async {
      final app = await open(tester, storefront: null);
      expect(find.text(words('en', 'small_shop_is_closed')), findsOneWidget);
      expect(find.byType(SmallShopBasket), findsNothing);
      expect(app.shop.askedAt('/goods'), isEmpty);

      await tester.tap(find.text(words('en', 'see_what_they_chose')));
      await app.letItFinish(tester);
      expect(find.byType(IdentityScreen), findsOneWidget);
      expect(find.byType(SmallShopScreen), findsNothing);
    });

    testWidgets('the basket has no line over it', (tester) async {
      await open(tester, at: RouterHelper.cartScreen);
      expect(find.byType(CartScreen), findsOneWidget);
      expect(find.byType(WayBackToTheSmallShop), findsNothing,
          reason: 'it takes no place');
      expect(find.byType(WayBackToTheSmallShop, skipOffstage: false),
          findsOneWidget);
    });
  });

  for (final (language, scale, brightness) in const [
    ('ar', 1.0, Brightness.light),
    ('en', 1.0, Brightness.dark),
    ('ar', 2.0, Brightness.dark),
    ('en', 2.0, Brightness.light),
  ]) {
    testWidgets(
        'it shows whose it is, their lists and the basket '
        '($language, ${brightness.name}, letters of $scale)', (tester) async {
      await open(tester,
          language: language,
          brightness: brightness,
          textScale: scale,
          isReduced: scale > 1,
          size: const Size(360, 5200));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Noura', findRichText: true), findsWidgets);
      expect(find.byType(ProductWidget), findsNWidgets(3));
      expect(find.text('My evening'), findsNWidgets(2));
      expect(find.textContaining(words(language, 'in_your_basket')),
          findsOneWidget);
      expect(find.text(words(language, 'to_the_basket')), findsOneWidget);
      expect(find.text('A whole month before it is here.'), findsOneWidget);
    });
  }

  testWidgets('a name over the page opens that list alone', (tester) async {
    await open(tester);
    Finder name(String words) => find.descendant(
        of: find.byType(LavkooTabs), matching: find.text(words));

    Future<void> choose(String words) async {
      await tester.ensureVisible(name(words));
      await tester.tap(name(words));
      await tester.pump(const Duration(seconds: 1));
    }

    await choose('Small gifts');
    expect(find.byType(ProductWidget), findsOneWidget);
    expect(find.text('A whole month before it is here.'), findsNothing);

    await choose(words('en', 'about_them'));
    expect(find.byType(ProductWidget), findsNothing);
    expect(find.text('A whole month before it is here.'), findsOneWidget);

    await choose(words('en', 'home'));
    expect(find.byType(ProductWidget), findsNWidgets(3));
  });

  testWidgets('it wears its own colours, and the basket those of the app',
      (tester) async {
    final app = await open(tester);
    final own = lookOf().palette.primary;
    expect(primaryOf(tester, find.byType(SmallShopBasket)),
        const Color(0xFF8E2F4F));
    expect(
        LavkooLook.of(tester.element(find.byType(ProductWidget).first))
            .typography
            .headingWeight,
        FontWeight.w800);

    await tester.tap(find.text(words('en', 'to_the_basket')));
    await app.letItFinish(tester);
    expect(find.byType(CartScreen), findsOneWidget);
    expect(primaryOf(tester, find.byType(WayBackToTheSmallShop)), own);
  });

  testWidgets(
      'the search asks among their goods alone, goes on, and says when there is nothing',
      (tester) async {
    final app = await open(tester);
    expect(app.shop.askedAt('/goods'), isEmpty,
        reason: 'a person has their lists, which came with the page');

    Future<void> lookFor(String words) async {
      await tester.enterText(find.byType(TextField), words);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await app.letItFinish(tester);
    }

    await lookFor('oil');
    expect([
      for (final one in app.shop.askedAt('/noura/goods')) one.uri.query
    ], [
      'page=1&q=oil',
      'page=2&q=oil',
    ]);
    expect(find.textContaining('oil'), findsWidgets);
    expect(find.text('My evening'), findsNothing);
    expect(find.byType(ProductWidget), findsNWidgets(3));

    await lookFor('nothing');
    expect(find.text(words('en', 'nothing_of_this_name_here')), findsOneWidget);
    await tester.tap(find.text(words('en', 'all_products')));
    await app.letItFinish(tester);
    expect(find.text('My evening'), findsNWidgets(2));
  });

  testWidgets('a search that is not answered can be asked again',
      (tester) async {
    var isBroken = true;
    final app = await open(tester, answering: (shop) {
      final goods = shop.answers['/noura/goods']!;
      shop.answers['/noura/goods'] =
          (asked) => isBroken ? refusedWith(500) : goods(asked);
    });
    await tester.enterText(find.byType(TextField), 'oil');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await app.letItFinish(tester);
    expect(find.byType(LavkooAskAgain), findsOneWidget);

    isBroken = false;
    await tester.tap(find.text(words('en', 'RETRY')));
    await app.letItFinish(tester);
    expect(find.byType(ProductWidget), findsNWidgets(3));
  });

  testWidgets('a shop shows all it sells under its lists', (tester) async {
    final app = await open(tester, sellsAll: true);
    expect(app.shop.askedAt('/noura/goods'), isNotEmpty);
    expect(find.text(words('en', 'all_products')), findsOneWidget);
    expect(find.byType(ProductWidget), findsNWidgets(6));
  });

  testWidgets('one that is gone says so', (tester) async {
    await open(tester,
        answering: (shop) =>
            shop.answers['/profiles/noura'] = (_) => refusedWith(404));
    expect(find.text(words('en', 'page_no_longer_here')), findsOneWidget);
  });

  testWidgets('one that did not come can be asked again', (tester) async {
    await open(tester,
        answering: (shop) =>
            shop.answers['/profiles/noura'] = (_) => refusedWith(500));
    expect(find.byType(LavkooAskAgain), findsOneWidget);
  });

  testWidgets('without a network it says so and asks for no goods',
      (tester) async {
    final app = await open(tester,
        inTheBasket: 0, answering: (shop) => shop.isOutOfReach = true);
    expect(find.byType(ProductWidget), findsNothing);
    expect(tester.takeException(), isNull);

    app.shop.isOutOfReach = false;
    final again = find.text(words('en', 'RETRY'));
    expect(again, findsWidgets);
    await tester.tap(again.first);
    await app.letItFinish(tester);
    expect(find.byType(ProductWidget), findsNWidgets(3));
  });

  testWidgets('a product opened in it is the page of the app, and leads back',
      (tester) async {
    final app = await open(tester);
    await tester.tap(find.text('Night oil 1').first);
    await app.letItFinish(tester);
    expect(find.byType(ProductDetails), findsOneWidget);
    expect(app.shop.askedAt('/products/details/night-oil-1'), hasLength(1));
    expect(primaryOf(tester, find.byType(WayBackFromAProduct)),
        const Color(0xFF8E2F4F));

    await tester.tap(find.textContaining('Back to the shop of'));
    await app.letItFinish(tester);
    expect(find.byType(ProductDetails), findsNothing);
    expect(find.byType(SmallShopScreen), findsOneWidget);
  });

  testWidgets(
      'the basket leads back to the same page of it, and the line can be taken away',
      (tester) async {
    final app = await open(tester);
    await tester.tap(find.text(words('en', 'to_the_basket')));
    await app.letItFinish(tester);
    expect(find.text(words('en', 'each_product_names_its_seller')),
        findsOneWidget);

    final asked = app.shop.askedAt('/profiles/noura').length;
    await tester.tap(find.textContaining('Back to the shop of'));
    await app.letItFinish(tester);
    expect(find.byType(CartScreen), findsNothing);
    expect(find.byType(SmallShopScreen), findsOneWidget);
    expect(app.shop.askedAt('/profiles/noura'), hasLength(asked),
        reason: 'the page stood there all the while');

    await tester.tap(find.text(words('en', 'to_the_basket')));
    await app.letItFinish(tester);
    await tester.tap(find.byTooltip('Close'));
    await app.letItFinish(tester);
    expect(find.textContaining('Back to the shop of'), findsNothing);
  });

  testWidgets('the checkout leads back to it, in the colours of the app',
      (tester) async {
    final app = await open(tester,
        answering: (shop) => shop.answers[AppConstants.referralAmountUri] =
            (_) => <String, Object>{'amount': 0});
    final own = lookOf().palette.primary;
    final navigator = Navigator.of(tester.element(find.byType(SmallShopScreen)),
        rootNavigator: true);
    navigator.push(MaterialPageRoute<void>(
        builder: (_) => CheckoutScreen(
            cartList: sl<CartController>().cartList,
            discount: 0,
            tax: 0,
            totalOrderAmount: 150,
            shippingFee: 0,
            quantity: 1,
            hasPhysical: true)));
    await app.letItFinish(tester);
    final line = find.descendant(
        of: find.byType(CheckoutScreen),
        matching: find.textContaining('Back to the shop of'));
    expect(line, findsOneWidget);
    expect(primaryOf(tester, find.byType(WayBackToTheSmallShop)), own);

    await tester.tap(line);
    await app.letItFinish(tester);
    expect(find.byType(CheckoutScreen), findsNothing);
    expect(find.byType(SmallShopScreen), findsOneWidget);
  });

  testWidgets('no way back stands where the shop wants none', (tester) async {
    await open(tester, storefront: {...anOpenOne, 'way_back': false});
    expect(find.byType(ProductWidget), findsNWidgets(3));
    expect(SmallShops.wayBack, isNull);
  });

  testWidgets('the way back is gone with the pages of people', (tester) async {
    await open(tester);
    expect(SmallShops.wayBack?.slug, 'noura');
    IdentityShop.hear(null);
    expect(SmallShops.wayBack, isNull);
  });

  testWidgets('it is told aloud by what it does', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    for (final label in ['share', 'search', 'to_the_basket']) {
      expect(
          find.byTooltip(words('en', label)).evaluate().length +
              find.bySemanticsLabel(words('en', label)).evaluate().length,
          greaterThan(0),
          reason: label);
    }
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  test('a look lays over that of the app only what the contract allows', () {
    final own = Experience.signature;
    final worn = own.wearing(const {
      'light': {'primary': '#8E2F4F', 'text': 'red', 'nobody': '#000000'},
      'typography': {'heading_weight': '800'},
      'nothing': 1,
    });
    expect(worn.light.primary, const Color(0xFF8E2F4F));
    expect(worn.light.text, own.light.text);
    expect(worn.dark, isNot(same(worn.light)));
    expect(own.wearing(const {}), own);
  });
}

/// An answer of the shop that is none.
ResponseBody refusedWith(int status) =>
    ResponseBody.fromString('{}', status, headers: const {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
