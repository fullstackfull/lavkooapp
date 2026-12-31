import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_need.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service_interface.dart';
import 'package:syriapharmacy/features/cart/screens/cart_screen.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_delivery_row.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_pay_bar.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:syriapharmacy/features/splash/domain/models/capabilities.dart';

import 'app_screen_harness.dart';

class _Basket implements CartServiceInterface {
  final List<Map<String, dynamic>> lines = [];

  void takesOne() => lines.add(<String, dynamic>{
        'id': 1,
        'product_id': 1,
        'name': 'Vitamin C',
        'seller_id': 1,
        'seller_is': 'admin',
        'shop_info': 'The shop',
        'price': 10.0,
        'quantity': 1,
        'discount': 0.0,
        'tax': 0.0,
        'tax_model': 'include',
        'cart_group_id': 'group',
        'shipping_type': 'order_wise',
        'shipping_cost': 0,
        'product_type': 'physical',
        'is_product_available': 1,
        'is_checked': 1,
        'product': <String, dynamic>{
          'id': 1,
          'name': 'Vitamin C',
          'minimum_order_qty': 1,
          'total_current_stock': 10,
        },
      });

  @override
  Future<dynamic> getCartList({String? couponCode}) async =>
      answered([...lines]);

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

/// The shop's two ways to send, the one chosen for the basket, and every choice it was told of.
class _Ways implements ShippingServiceInterface {
  _Ways({this.chosen, this.refuses = false});

  int? chosen;
  final bool refuses;
  final List<(int?, String?)> told = [];

  @override
  Future<dynamic> getShippingMethod(int? sellerId, String? type) async =>
      answered([
        {'id': 21, 'title': 'To the door', 'cost': 3, 'duration': '2 days'},
        {'id': 22, 'title': 'The same day', 'cost': 5, 'duration': '6 hours'},
      ]);

  @override
  Future<dynamic> addShippingMethod(int? id, String? cartGroupId) async {
    told.add((id, cartGroupId));
    // The shop refuses inside of a 200.
    if (refuses) {
      return answered({
        'errors': [
          {'code': 'id', 'message': 'This way is not offered.'}
        ]
      });
    }
    chosen = id;
    return answered('added');
  }

  @override
  Future<dynamic> getChosenShippingMethod() async => answered([
        if (chosen != null)
          {
            'cart_group_id': 'group',
            'shipping_method_id': chosen,
            'shipping_cost': chosen == 21 ? 3 : 5,
            'is_check_item_exist': 1
          }
      ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Coupons implements CouponServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _SignedIn implements AuthServiceInterface {
  @override
  bool isLoggedIn() => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A shop whose orders are made on one page does not have its customers say how one is sent: where nothing was chosen, the first way there is counts, and it can
/// be changed in the basket.
///
///   flutter test test/the_first_way_of_delivery_is_taken_for_the_customer_test.dart
void main() {
  late _Basket basket;
  late CartController cart;

  Future<void> turnsPass(WidgetTester tester) async {
    for (var turn = 0; turn < 5; turn++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(
    WidgetTester tester,
    _Ways ways, {
    String sentBy = 'inhouse_shipping',
    String pricedBy = 'order_wise',
    bool isEmpty = false,
    bool isOnOnePage = true,
  }) async {
    basket = _Basket();
    if (!isEmpty) basket.takesOne();
    cart = CartController(cartServiceInterface: basket);
    await ScreenHarness.open(tester,
        config: shopConfig(shippingMethod: sentBy, systemTaxIncludeStatus: 1)
          ..inhouseSelectedShippingType = pricedBy
          ..capabilities = Capabilities.fromConfig({
            'features': {Capabilities.orderOnOnePage: isOnOnePage}
          }),
        screen: const CartScreen(),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<CartController>.value(value: cart),
          ChangeNotifierProvider<ShippingController>.value(
              value: ShippingController(shippingServiceInterface: ways)),
          ChangeNotifierProvider<AuthController>.value(
              value: AuthController(authServiceInterface: _SignedIn())),
          ChangeNotifierProvider<CouponController>.value(
              value: CouponController(couponRepo: _Coupons())),
        ]);
    await turnsPass(tester);
  }

  double total(WidgetTester tester) =>
      tester.widget<CartPayBar>(find.byType(CartPayBar)).total;

  LavkooNeed row(WidgetTester tester) =>
      tester.widget<LavkooNeed>(find.descendant(
          of: find.byType(CartDeliveryRow), matching: find.byType(LavkooNeed)));

  testWidgets('it is taken, shown and counted, and another can be chosen',
      (tester) async {
    final ways = _Ways();
    await open(tester, ways);

    expect(ways.told, [(21, 'all_cart_group')]);
    expect(row(tester).title, 'To the door');
    expect(total(tester), 13);

    await tester.tap(find.byType(CartDeliveryRow));
    await turnsPass(tester);
    await tester.tap(find.text('The same day'));
    await tester.pump();
    await tester.tap(find.text(words('en', 'select')));
    await turnsPass(tester);

    expect(ways.told, [(21, 'all_cart_group'), (22, 'all_cart_group')]);
    expect(row(tester).title, 'The same day');
    expect(total(tester), 15);
  });

  testWidgets('it is taken as soon as something is in a basket that was empty',
      (tester) async {
    final ways = _Ways();
    await open(tester, ways, isEmpty: true);
    expect(ways.told, isEmpty);

    basket.takesOne();
    await cart.getCartData(tester.element(find.byType(CartScreen)));
    await turnsPass(tester);

    expect(ways.told, [(21, 'all_cart_group')]);
    expect(row(tester).title, 'To the door');
  });

  testWidgets('what the customer chose stays', (tester) async {
    final ways = _Ways(chosen: 22);
    await open(tester, ways);

    expect(ways.told, isEmpty);
    expect(row(tester).title, 'The same day');
  });

  testWidgets('refused, it is left to the customer and not asked for again',
      (tester) async {
    final ways = _Ways(refuses: true);
    await open(tester, ways);
    await cart.readAgain();
    await turnsPass(tester);

    expect(ways.told, [(21, 'all_cart_group')]);
    expect(row(tester).isGiven, isFalse);
    expect(total(tester), 10);
  });

  testWidgets('it is left to the customer where orders have their pages',
      (tester) async {
    final ways = _Ways();
    await open(tester, ways, isOnOnePage: false);

    expect(ways.told, isEmpty);
    expect(row(tester).isGiven, isFalse);
  });

  for (final (String sentBy, String pricedBy) in [
    ('sellerwise_shipping', 'order_wise'),
    ('inhouse_shipping', 'category_wise'),
    ('inhouse_shipping', 'product_wise'),
  ]) {
    testWidgets('nothing is taken with $sentBy, $pricedBy', (tester) async {
      final ways = _Ways();
      await open(tester, ways, sentBy: sentBy, pricedBy: pricedBy);

      expect(ways.told, isEmpty);
    });
  }
}
