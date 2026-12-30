import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service_interface.dart';
import 'package:syriapharmacy/features/cart/screens/cart_screen.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_delivery_row.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service_interface.dart';

import 'app_screen_harness.dart';

class _Basket implements CartServiceInterface {
  final List<Map<String, dynamic>> lines = [];

  void takes({required int product, required int shop}) =>
      lines.add(<String, dynamic>{
        'id': product,
        'product_id': product,
        'name': 'Vitamin C',
        'seller_id': shop,
        'seller_is': 'seller',
        'shop_info': 'Shop $shop',
        'price': 10.0,
        'quantity': 1,
        'discount': 0.0,
        'tax': 0.0,
        'tax_model': 'include',
        'cart_group_id': 'group-$shop',
        'shipping_type': 'order_wise',
        'shipping_cost': 0,
        'product_type': 'physical',
        'is_product_available': 1,
        'is_checked': 1,
        'product': <String, dynamic>{
          'id': product,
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

/// Every shop sends in its own way, and says so to whoever asks.
class _Shops implements ShippingServiceInterface {
  final List<int?> asked = [];
  final Map<String?, int?> chosen = {};

  @override
  Future<dynamic> getShippingMethod(int? sellerId, String? type) async {
    asked.add(sellerId);
    return answered([
      {'id': 100 + sellerId!, 'title': 'The van of shop $sellerId', 'cost': 3}
    ]);
  }

  @override
  Future<dynamic> addShippingMethod(int? id, String? cartGroupId) async {
    chosen[cartGroupId] = id;
    return answered('added');
  }

  @override
  Future<dynamic> getChosenShippingMethod() async => answered([
        for (final MapEntry(key: group, value: way) in chosen.entries)
          {
            'cart_group_id': group,
            'shipping_method_id': way,
            'shipping_cost': 3,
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

/// The basket of the bottom bar is built with the app and stays while the customer shops, so it opens empty and fills later.
void main() {
  testWidgets(
      'the ways of a shop whose product came in after the page was built are offered',
      (tester) async {
    final basket = _Basket();
    final shops = _Shops();
    final cart = CartController(cartServiceInterface: basket);
    final shipping = ShippingController(shippingServiceInterface: shops);

    await ScreenHarness.open(tester,
        config: shopConfig(shippingMethod: 'sellerwise_shipping')
          ..businessMode = 'multi',
        screen: const CartScreen(),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<CartController>.value(value: cart),
          ChangeNotifierProvider<ShippingController>.value(value: shipping),
          ChangeNotifierProvider<AuthController>.value(
              value: AuthController(authServiceInterface: _SignedIn())),
          ChangeNotifierProvider<CouponController>.value(
              value: CouponController(couponRepo: _Coupons())),
        ]);

    Future<void> comesIn({required int product, required int shop}) async {
      basket.takes(product: product, shop: shop);
      await cart.getCartData(tester.element(find.byType(CartScreen)));
      for (var turn = 0; turn < 4; turn++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await comesIn(product: 1, shop: 7);

    expect(shops.asked, [7]);
    expect(shipping.isUnsent('group-7'), isTrue);

    await tester.tap(find.byType(CartDeliveryRow));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The van of shop 7'));
    await tester.pump();
    await tester.tap(find.text(words('en', 'select')));
    await tester.pumpAndSettle();
    expect(shops.chosen, {'group-7': 107});

    shops.asked.clear();
    await comesIn(product: 2, shop: 7);
    expect(shops.asked, isEmpty, reason: 'nothing new to be asked for');

    await comesIn(product: 3, shop: 8);
    expect(shops.asked, [7, 8]);
    expect(shipping.isUnsent('group-7'), isFalse);
    expect(shipping.isUnsent('group-8'), isTrue);
  });
}
