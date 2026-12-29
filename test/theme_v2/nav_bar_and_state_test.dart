import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_goal.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service_interface.dart';
import 'package:syriapharmacy/features/dashboard/models/navigation_model.dart';
import 'package:syriapharmacy/features/dashboard/widgets/lavkoo_nav_bar.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import 'worn.dart';

class _Cart implements CartServiceInterface {
  int asked = 0;

  /// How far each line has come towards free delivery, as its shop says; null where it has none.
  List<int?> ways = const [null, null, null];

  @override
  Future<dynamic> getCartList({String? couponCode}) async {
    asked++;
    return answered([
      for (var id = 1; id < 4; id++)
        {
          'id': id,
          'product_id': id,
          'name': 'Oil',
          'seller_id': 1,
          'seller_is': 'admin',
          'price': 10.0,
          'quantity': 2,
          'discount': 0.0,
          'tax': 0.0,
          'cart_group_id': 'admin-1',
          'is_checked': 1,
          'shipping_cost': 0,
          'free_delivery_order_amount': {
            'status': ways[id - 1] == null ? 0 : 1,
            'amount': 200,
            'percentage': ways[id - 1] ?? 0,
            'amount_need': 0,
            'shipping_cost_saved': 0,
          },
        }
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Tabs, as the dashboard keeps them: a stack that is told which to show.
class _Tabs extends StatefulWidget {
  const _Tabs();

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final names = ['home', 'categories', 'wishList', 'cart'];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _index, children: [
        for (final name in names)
          Padding(
              padding: const EdgeInsets.all(30),
              child: TextField(key: ValueKey(name))),
      ]),
      bottomNavigationBar: LavkooNavBar(
        look: look,
        currentIndex: _index,
        onTap: (index) => setState(() => _index = index),
        screens: [
          for (final name in names)
            NavigationModel(
                name: name,
                icon: '',
                screen: const SizedBox(),
                showCartIcon: name == 'cart'),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(readTheAppsLetters);

  late _Cart server;
  late CartController cart;

  Widget app(LavkooLook look, {String language = 'en', double scale = 1}) =>
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          theme: signatureTheme(look, languageCode: language),
          themeAnimationDuration: Duration.zero,
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: appLocalizations,
          builder: (context, page) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: page!),
          home: const _Tabs(),
        ),
      );

  setUp(() async {
    server = _Cart();
    cart = CartController(cartServiceInterface: server);
  });

  Future<void> open(WidgetTester tester, Widget app) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    await cart.getCartData(tester.element(find.byType(Scaffold)),
        reload: false);
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('each tab keeps what was written in it', (tester) async {
    await open(tester, app(lookOf()));
    await tester.enterText(find.byKey(const ValueKey('home')), 'oil');

    await tester.tap(find.text(words('en', 'categories')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('oil'), findsNothing);

    await tester.tap(find.text(words('en', 'home')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('oil'), findsOneWidget);
  });

  testWidgets('its places are large enough, named, and say what is chosen',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, app(lookOf()));

    for (final key in ['home', 'categories', 'tab_search', 'wishList']) {
      final place =
          tester.getSemantics(find.bySemanticsLabel(words('en', key)));
      expect(place.rect.width, greaterThanOrEqualTo(48), reason: key);
      expect(place.rect.height, greaterThanOrEqualTo(48), reason: key);
    }
    expect(tester.getSemantics(find.bySemanticsLabel(words('en', 'home'))),
        isSemantics(isSelected: true, isButton: true, hasTapAction: true));
    expect(find.bySemanticsLabel('${words('en', 'cart')}, 3'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the bag tells how near free delivery is, where a shop has it',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, app(lookOf()));
    expect(find.byType(LavkooGoalRing), findsNothing);

    Future<void> comes(List<int?> ways) async {
      server.ways = ways;
      await cart.getCartData(tester.element(find.byType(Scaffold)),
          reload: false);
      await tester.pumpAndSettle();
    }

    // As far as the shop that has come least.
    await comes(const [80, 35, null]);
    expect(tester.widget<LavkooGoalRing>(find.byType(LavkooGoalRing)).reached,
        .35);
    final bag = words('en', 'cart');
    expect(
        find.bySemanticsLabel(
            '$bag, 3, ${words('en', 'towards_free_delivery')} 35%'),
        findsOneWidget);

    await comes(const [100, 100, 100]);
    expect(
        find.bySemanticsLabel(
            '$bag, 3, ${words('en', 'you_got_free_delivery')}'),
        findsOneWidget);
    semantics.dispose();
  });

  testWidgets('its lamp ends on the tab that was chosen last', (tester) async {
    await open(tester, app(lookOf()));
    Rect chosen(String key) => tester.getRect(find
        .ancestor(
            of: find.text(words('en', key)), matching: find.byType(InkResponse))
        .first);
    final lamp = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_Lamp');

    await tester.tap(find.text(words('en', 'cart')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text(words('en', 'categories')));
    await tester.pumpAndSettle();
    expect(tester.getCenter(lamp).dx,
        moreOrLessEquals(chosen('categories').center.dx, epsilon: .5));
  });

  for (final language in ['en', 'ar']) {
    testWidgets('all its words are written in one size, in $language',
        (tester) async {
      await open(tester, app(lookOf(), language: language));
      for (final (width, isWhole) in [(360.0, true), (320.0, false)]) {
        tester.view.physicalSize = Size(width, 740);
        await tester.pumpAndSettle();
        final heights = {
          for (final key in [
            'home', 'categories', 'tab_search', 'wishList', 'cart' //
          ])
            tester
                .getRect(find.text(words(language, key)))
                .height
                .toStringAsFixed(1)
        };
        expect(heights, hasLength(1), reason: '$width: $heights');
        if (isWhole) expect(double.parse(heights.single), closeTo(16, .3));
      }
    });

    testWidgets('large words fit in it, in $language', (tester) async {
      await open(tester, app(lookOf(), language: language, scale: 1.3));
      expect(tester.takeException(), isNull);

      final home = tester.getCenter(find.text(words(language, 'home'))).dx;
      final basket = tester.getCenter(find.text(words(language, 'cart'))).dx;
      expect(home < basket, language == 'en');
    });
  }

  testWidgets(
      'another look, light and dark, and another language leave the tab, the '
      'words and the cart as they are, and ask the server nothing',
      (tester) async {
    await open(tester, app(lookOf()));
    await tester.tap(find.text(words('en', 'categories')));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byKey(const ValueKey('categories')), 'serum');
    final asked = server.asked;

    for (final next in [
      app(lookOf(const {}, Brightness.dark)),
      app(lookOf({
        'components': {'mobile_nav': 'docked'},
        'glass': {'enabled': false},
      })),
      app(lookOf(), language: 'ar'),
      app(lookOf()),
    ]) {
      await tester.pumpWidget(next);
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('serum'), findsOneWidget);
      expect(cart.cartList, hasLength(3));
      expect(tester.takeException(), isNull);
    }
    expect(server.asked, asked);
  });
}
