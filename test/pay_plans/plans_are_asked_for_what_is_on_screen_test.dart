import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/pay_plans/controllers/plans_asking.dart';
import 'package:syriapharmacy/features/pay_plans/domain/models/pay_plans.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

import 'trial_plans.dart';

PlansAsked _of(String variant, {int quantity = 1, String seen = ''}) =>
    PlansAsked.product(
        product: 9,
        variant: variant,
        quantity: quantity,
        currency: 'KWD',
        seen: seen);

List<String> _keys(PlansAsking asking) =>
    [for (final one in asking.companies) one.key];

void main() {
  test('what is sent names the choice and no price', () {
    expect(_of('Red-50ml', quantity: 2, seen: '48.000').query, {
      'quantity': '2',
      'variant': 'Red-50ml',
      'current_currency_code': 'KWD'
    });
    expect(
        const PlansAsked.basket(coupon: 'SUMMER', currency: 'SAR', seen: '1:2')
            .query,
        {'coupon_code': 'SUMMER', 'current_currency_code': 'SAR'});
  });

  test(
      'every figure is the one the shop wrote, and the first is not in the rest',
      () {
    final plan = PayPlans.fromJson(answerOf([moon()]))
        .companies
        .values
        .single
        .plans
        .single;
    expect(plan.first.amount, '9.000 KWD');
    expect([for (final one in plan.later) one.amount],
        ['5.000 KWD', '5.000 KWD', '5.000 KWD']);
    expect(plan.total, '24.000 KWD');
  });

  test('a company without a plan of its own for an app is left out', () {
    final answer = answerOf([
      four(),
      {'key': 'trial_widget', 'name': 'Trial', 'plans': [], 'widget': {}}
    ]);
    expect(PayPlans.fromJson(answer).companies.keys, ['trial_four']);
  });

  test('only a safe address leads to the terms', () {
    final plan = PayPlans.fromJson(answerOf([
      company('trial_four', 'Trial', '',
          payments: ['1.000'], total: '1.000', terms: 'javascript:alert(1)')
    ])).companies.values.single.plans.single;
    expect(plan.terms, isNull);
  });

  testWidgets('a late answer of a kind already left is thrown away',
      (tester) async {
    final late = Completer<Map<String, dynamic>>();
    final shop = TrialPlans((asked, _) =>
        asked.variant == 'Red' ? late.future : answerOf([moon()]));
    final asking = PlansAsking(repository: shop, guest: () => null);
    asking.ask(_of('Red'));
    await tester.pump();
    asking.ask(_of('Blue'));
    await tester.pump(PlansAsking.rest);
    await tester.pump();
    expect(shop.given.first!.isCancelled, isTrue);

    late.complete(answerOf([four()]));
    await tester.pump();
    expect(_keys(asking), ['trial_moon']);

    asking.ask(_of('Red'));
    await tester.pump(PlansAsking.rest);
    await tester.pump();
    expect(shop.asked.length, 3, reason: 'what was given up is not kept');
    asking.dispose();
    await tester.pump(PlansAsking.patience);
  });

  testWidgets(
      'a finger that goes through the numbers asks once, and back is not asked again',
      (tester) async {
    final shop = TrialPlans((_, __) => answerOf([four()]));
    final asking = PlansAsking(repository: shop, guest: () => null);
    asking.ask(_of('Red'));
    await tester.pump();
    for (var number = 2; number < 7; number++) {
      asking.ask(_of('Red', quantity: number));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(PlansAsking.rest);
    expect([for (final (one, _) in shop.asked) one.quantity], [1, 6]);

    asking.ask(_of('Red'));
    await tester.pump(PlansAsking.rest);
    expect(shop.asked.length, 2);
    expect(_keys(asking), ['trial_four']);
    asking.dispose();
    await tester.pump(PlansAsking.patience);
  });

  testWidgets('a company that does not answer leaves the others standing',
      (tester) async {
    final shop = TrialPlans((_, company) => switch (company) {
          null => answerOf([four()], waiting: ['trial_moon', 'trial_slow']),
          'trial_moon' => answerOf([moon()]),
          _ => throw TimeoutException('down'),
        });
    final asking = PlansAsking(repository: shop, guest: () => null);
    asking.ask(_of('Red'));
    await tester.pump();
    await tester.pump();
    expect(_keys(asking), ['trial_four', 'trial_moon']);
    expect(asking.isWaiting, isFalse);
    asking.dispose();
    await tester.pump(PlansAsking.patience);
  });

  testWidgets(
      'a shop that never answers is waited for no longer than it may be',
      (tester) async {
    final asking = PlansAsking(
        repository:
            TrialPlans((_, __) => Completer<Map<String, dynamic>>().future),
        guest: () => null);
    asking.ask(_of('Red'));
    await tester.pump();
    expect(asking.isWaiting, isTrue);
    await tester.pump(PlansAsking.patience);
    expect(asking.isWaiting, isFalse);
    expect(asking.companies, isEmpty);
    asking.dispose();
  });

  group('the list of ways to pay', () {
    Map<String, dynamic> way(String key) => {
          'key_name': key,
          'additional_datas': {'gateway_title': key, 'gateway_image': ''}
        };

    test('names a company once when both lists do', () {
      final config = ConfigModel.fromJson({
        'payment_methods': [way('trial_card'), way('trial_four')],
        'storefront_pay_later_methods': [way('trial_four')],
      });
      expect([for (final one in config.checkoutPaymentMethods) one.keyName],
          ['trial_card', 'trial_four']);
      expect(config.checkoutPaymentMethods.last, isA<PayLaterMethod>());
    });

    test('an older server says nothing of plans, and is asked nothing', () {
      expect(ConfigModel.fromJson({}).showsPlansOfAProduct, isFalse);
      final told = ConfigModel.fromJson({
        'pay_plans': {'product': true, 'cart': false}
      });
      expect((told.showsPlansOfAProduct, told.showsPlansOfTheBasket),
          (true, false));
    });
  });
}
