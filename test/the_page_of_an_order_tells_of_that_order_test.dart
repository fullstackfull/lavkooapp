import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';

import 'app_screen_harness.dart';

/// Knows the orders 7 and 8 and no other.
class _Shop implements OrderDetailsServiceInterface {
  @override
  Future<dynamic> getOrderDetails(String orderID) async =>
      answered(<dynamic>[]);

  @override
  Future<dynamic> getOrderFromOrderId(String orderID) async =>
      orderID == '7' || orderID == '8'
          ? answered(<String, dynamic>{
              'id': int.parse(orderID),
              'order_status': orderID == '7' ? 'canceled' : 'delivered',
              'order_amount': 10,
              'discount_amount': 0,
              'shipping_cost': 0,
              'extra_discount': 0,
            })
          : ApiResponseModel<dynamic>.withError('Not found');

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

void main() {
  late OrderDetailsController orders;

  setUp(() =>
      orders = OrderDetailsController(orderDetailsServiceInterface: _Shop()));
  tearDown(() => orders.dispose());

  Future<void> ask(int id) async {
    await orders.getOrderDetails('$id');
    await orders.getOrderFromOrderId('$id');
  }

  test('an order is shown once it has come', () async {
    expect(orders.holds(7), isFalse);

    await ask(7);

    expect(orders.holds(7), isTrue);
    expect(orders.isUnreadable, isFalse);
  });

  test('the order looked at before is never shown for the next one', () async {
    await ask(7);

    await orders.getOrderDetails('8');
    expect(orders.holds(8), isFalse);

    await orders.getOrderFromOrderId('8');
    expect(orders.holds(8), isTrue);
    expect(orders.orders!.orderStatus, 'delivered');
  });

  test('an order the shop does not know is told as such', () async {
    await ask(7);

    await ask(9);

    expect(orders.holds(9), isFalse);
    expect(orders.isUnreadable, isTrue);
  });
}
