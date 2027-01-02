import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/cart/domain/models/cart_bill.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/pay_plans/controllers/plans_asking.dart';
import 'package:syriapharmacy/features/pay_plans/domain/models/pay_plans.dart';
import 'package:syriapharmacy/features/pay_plans/domain/repositories/pay_plans_repository.dart';
import 'package:syriapharmacy/features/pay_plans/pay_later_preference.dart';
import 'package:syriapharmacy/features/pay_plans/widgets/later_under_a_price.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import '../theme_v2/worn.dart';
import 'trial_plans.dart';

final _product = ProductDetailsModel.fromJson({
  'id': 9,
  'name': 'Trial scent',
  'slug': 'trial-scent',
  'added_by': 'admin',
  'user_id': 1,
  'product_type': 'physical',
  'unit_price': 24,
  'purchase_price': 0,
  'request_status': 1,
  'discount': 0,
  'discount_type': 'flat',
  'minimum_order_qty': 1,
  'current_stock': 9,
  'variant_product': 1,
  'attributes': <int>[],
  'choice_options': [
    {
      'name': 'choice_1',
      'title': 'Size',
      'options': ['50 ml', '100 ml']
    }
  ],
  'variation': [
    {'type': '50 ml', 'price': 24, 'sku': 'a', 'qty': 5},
    {'type': '100 ml', 'price': 40, 'sku': 'b', 'qty': 5},
  ],
});

void main() {
  setUpAll(readTheAppsLetters);
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PayLaterPreference.gateway = PayLaterPreference.plan = null;
  });
  tearDown(di.sl.reset);

  final chosen = ValueNotifier(ProductChoice(_product));

  Future<TrialPlans> open(WidgetTester tester, TrialPlans shop,
      {bool isShown = true,
      String language = 'en',
      double textScale = 1,
      Brightness brightness = Brightness.light}) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    chosen.value = ProductChoice(_product);
    di.sl.registerSingleton<PayPlansRepositoryInterface>(shop);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        ChangeNotifierProvider<SplashController>(
            create: (_) =>
                SplashWithConfig(shopConfig()..showsPlansOfAProduct = isShown)),
      ],
      child: wearing(
          lookOf(const {}, brightness),
          SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ValueListenableBuilder(
                  valueListenable: chosen,
                  builder: (_, choice, __) =>
                      LaterForAProduct(choice: choice))),
          language: language,
          textScale: textScale),
    ));
    await tester.pumpAndSettle();
    return shop;
  }

  TrialPlans both(String language) => TrialPlans((_, __) =>
      answerOf([four(language: language), moon(language: language)]));

  testWidgets('a shop that shows none is asked nothing and has no space for it',
      (tester) async {
    final shop = await open(tester, both('en'), isShown: false);
    expect(shop.asked, isEmpty);
    expect(tester.getSize(find.byType(LaterForAProduct)).height, 0);
  });

  testWidgets('where there is no plan the space closes', (tester) async {
    await open(tester, TrialPlans((_, __) => answerOf([])));
    expect(tester.getSize(find.byType(LaterForAProduct)).height, 0);
    await tester.pump(PlansAsking.patience);
  });

  for (final language in ['en', 'ar']) {
    for (final (scale, brightness) in [
      (1.0, Brightness.light),
      (2.0, Brightness.dark)
    ]) {
      testWidgets('several are looked at and compared, $language at $scale',
          (tester) async {
        final hears = tester.ensureSemantics();
        final shop = await open(tester, both(language),
            language: language, textScale: scale, brightness: brightness);
        expect(tester.takeException(), isNull);
        expect(find.text(four(language: language)['plans'][0]['line']),
            findsOneWidget);

        await tester.tap(
            find.bySemanticsLabel(moon(language: language)['name'] as String));
        await tester.pumpAndSettle();
        expect(find.text(moon(language: language)['plans'][0]['line']),
            findsOneWidget);
        expect(find.text(four(language: language)['plans'][0]['line']),
            findsNothing);
        expect(PayLaterPreference.gateway, 'trial_moon');
        expect(shop.asked.length, 1, reason: 'looking starts nothing');

        final compare =
            find.text(words(language, 'pay_plan_compare_the_plans'));
        await tester.ensureVisible(compare);
        await tester.tap(compare);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(words(language, 'pay_plan_today')), findsNWidgets(2));
        expect(
            find.text(
                words(language, 'pay_plan_the_provider_decides_when_you_pay')),
            findsOneWidget);
        hears.dispose();
        await tester.pump(PlansAsking.patience);
      });
    }
  }

  testWidgets('another size is another question, and the company stays',
      (tester) async {
    final shop = await open(tester, both('en'));
    await tester.tap(find.text('Trial moon'));
    await tester.pumpAndSettle();
    chosen.value = chosen.value.copyWith(options: [1], quantity: 2);
    await tester.pump(PlansAsking.rest);
    await tester.pumpAndSettle();

    expect(shop.asked.last.$1.variant, '100 ml');
    expect(shop.asked.last.$1.quantity, 2);
    expect(find.text(moon()['plans'][0]['line']), findsOneWidget);
    expect(find.textContaining('24.000 KWD'), findsOneWidget,
        reason: 'what two of them cost is said, for the price is of one');
    await tester.pump(PlansAsking.patience);
  });

  for (final (language, scale) in [('en', 1.0), ('ar', 2.0)]) {
    testWidgets(
        'one lender has several plans, a bank stands apart, $language at $scale',
        (tester) async {
      await open(
          tester,
          TrialPlans((_, __) =>
              answerOf(inPounds(language: language), amount: '2400.00 EGP')),
          language: language,
          textScale: scale);
      final all = inPounds(language: language);
      expect(tester.takeException(), isNull);
      expect(find.text(all[0]['name']), findsOneWidget);
      expect(find.byType(Divider), findsOneWidget,
          reason: 'between the lenders and the bank');
      expect(find.text(all[0]['plans'][0]['line']), findsOneWidget);

      final longer = find.text(all[0]['plans'][1]['payments_words']);
      await tester.ensureVisible(longer);
      await tester.tap(longer);
      await tester.pumpAndSettle();
      expect(find.text(all[0]['plans'][1]['line']), findsOneWidget);
      expect(PayLaterPreference.gateway, 'pay_later:valu');
      expect(PayLaterPreference.plan, all[0]['plans'][1]['promise']);

      await tester.ensureVisible(find.text(all[2]['name']));
      await tester.tap(find.text(all[2]['name']));
      await tester.pumpAndSettle();
      final later = words(language, 'pay_plan_see_the_plans_when_you_pay');
      expect(find.text(later), findsOneWidget);

      final compare = find.text(words(language, 'pay_plan_compare_the_plans'));
      await tester.ensureVisible(compare);
      await tester.tap(compare);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(words(language, 'pay_plan_today')), findsNWidgets(4));
      expect(find.text(later), findsNWidgets(2));
      await tester.pump(PlansAsking.patience);
    });
  }

  testWidgets(
      'the basket keeps the length that was chosen and says that its plan is another',
      (tester) async {
    PayLaterPreference.gateway = 'pay_later:valu';
    PayLaterPreference.plan = inPounds()[0]['plans'][1]['promise'];
    di.sl.registerSingleton<PayPlansRepositoryInterface>(TrialPlans(
        (asked, _) => answerOf(inPounds(
            pieces: asked.seen == 'one' ? 1 : 2,
            isTheLongOneGone: asked.seen == 'gone'))));
    Future<void> show(String seen) async {
      await tester.pumpWidget(MultiProvider(
          providers: aShopOfFakes(
              DynamicThemeController(
                  dynamicThemeServiceInterface: FakeThemeService()),
              ThemeEngine.buildRegistry(),
              await SharedPreferences.getInstance()),
          child: wearing(
              lookOf(),
              SingleChildScrollView(
                  child: LaterUnderAPrice(
                      asked: PlansAsked.basket(seen: seen))))));
      await tester.pumpAndSettle();
    }

    final notice = find.text(words(
        'en', 'pay_plan_this_plan_is_another_than_the_one_you_looked_at'));
    await show('one');
    expect(notice, findsNothing);

    await show('two');
    final twice = inPounds(pieces: 2)[0]['plans'] as List;
    expect(find.text(twice[1]['line']), findsOneWidget);
    expect(notice, findsOneWidget);

    await tester
        .tap(find.text(words('en', 'pay_plan_i_have_seen_the_new_plan')));
    await tester.pumpAndSettle();
    expect(notice, findsNothing);
    expect(PayLaterPreference.plan, twice[1]['promise']);

    await show('gone');
    expect(find.text(twice[0]['line']), findsOneWidget);
    expect(notice, findsOneWidget, reason: 'the plan that was chosen ended');
    await tester.pump(PlansAsking.patience);
  });

  testWidgets(
      'the basket is asked about by its own switch, and not when nothing of it is chosen',
      (tester) async {
    final shop = TrialPlans((_, __) => answerOf([four()]));
    final config = shopConfig()..showsPlansOfAProduct = true;
    Future<void> show({required bool isChosen}) async {
      final line = CartModel.fromJson({
        'id': 1,
        'product_id': 9,
        'quantity': 2,
        'price': 24,
        'discount': 0,
        'tax': 0,
        'shipping_cost': 0,
        'cart_group_id': 'a',
        'seller_id': 1,
        'seller_is': 'admin',
        'product_type': 'physical',
        'is_checked': isChosen ? 1 : 0,
      })
        ..isChecked = isChosen;
      await tester.pumpWidget(MultiProvider(
        providers: [
          ...aShopOfFakes(
              DynamicThemeController(
                  dynamicThemeServiceInterface: FakeThemeService()),
              ThemeEngine.buildRegistry(),
              await SharedPreferences.getInstance()),
          ChangeNotifierProvider<SplashController>(
              key: UniqueKey(), create: (_) => SplashWithConfig(config)),
        ],
        child: wearing(
            lookOf(),
            LaterForTheBasket(
                bill: CartBill([line], sending: const [], isTaxApart: false))),
      ));
      await tester.pumpAndSettle();
    }

    di.sl.registerSingleton<PayPlansRepositoryInterface>(shop);
    await show(isChosen: true);
    expect(shop.asked, isEmpty, reason: 'the switch of a product is not its');

    config.showsPlansOfTheBasket = true;
    await show(isChosen: false);
    expect(shop.asked, isEmpty);
    await show(isChosen: true);
    await tester.pump(PlansAsking.rest);
    expect(shop.asked.single.$1.isOfTheBasket, isTrue);
    await tester.pump(PlansAsking.patience);
  });
}
