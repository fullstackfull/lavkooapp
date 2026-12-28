import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order/domain/services/order_service_interface.dart';

import 'app_screen_harness.dart';

/// A shop that answers only when it is told to, so that a later question can be answered before an earlier one.
class _ASlowShop implements OrderServiceInterface {
  final List<({String status, int page, Completer<dynamic> answer})> asked = [];

  @override
  Future<dynamic> getOrderList(int offset, String status,
      {String? type, String? market}) {
    final Completer<dynamic> answer = Completer<dynamic>();
    asked.add((status: status, page: offset, answer: answer));

    return answer.future;
  }

  /// Answers the oldest question about [status] that is still open with as many orders as [total] says.
  Future<void> says(String status, {required int total, int page = 1}) async {
    asked
        .firstWhere((one) =>
            one.status == status && one.page == page && !one.answer.isCompleted)
        .answer
        .complete(answered(<String, dynamic>{
          'total_size': total,
          'limit': '10',
          'offset': '$page',
          'orders': <dynamic>[],
        }));
    await pumpEventQueue();
  }

  Future<void> refuses(String status, {int page = 1}) async {
    asked
        .firstWhere((one) =>
            one.status == status && one.page == page && !one.answer.isCompleted)
        .answer
        .complete(ApiResponseModel<dynamic>.withError('it is not to be read'));
    await pumpEventQueue();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// The history of a customer drew under one heading what had been asked for under another, whenever the answers came in another order than
/// the questions: running orders were delivered ones, and the shelf of the home page emptied the page of orders.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _ASlowShop shop;
  late OrderController orders;

  setUp(() {
    final AppDatabase database =
        AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    shop = _ASlowShop();
    orders =
        OrderController(orderServiceInterface: shop, localDatabase: database);
    addTearDown(orders.dispose);
  });

  test('what was asked for under a heading that was left is not shown',
      () async {
    orders
      ..setIndex(0)
      ..setIndex(1);
    await pumpEventQueue();

    await shop.says('delivered', total: 4);
    await shop.says('ongoing', total: 2);

    expect(orders.orderModel?.totalSize, 4);
  });

  test('what the home page offers to order again leaves the history as it is',
      () async {
    orders.setIndex(0);
    await pumpEventQueue();
    await shop.says('ongoing', total: 2);

    unawaited(orders.getOrderList(1, 'delivered', type: 'reorder'));
    await pumpEventQueue();
    expect(orders.orderModel?.totalSize, 2);

    await shop.says('delivered', total: 4);
    expect(orders.orderModel?.totalSize, 2);
    expect(orders.deliveredOrderModel?.totalSize, 4);
  });

  test('a page of a history that was left is given up without a word',
      () async {
    orders.setIndex(0);
    await pumpEventQueue();
    await shop.says('ongoing', total: 12);

    unawaited(orders.getOrderList(2, 'ongoing'));
    await pumpEventQueue();
    orders.setIndex(1);
    await pumpEventQueue();
    await shop.says('ongoing', total: 12, page: 2);
    expect(orders.orderModel, isNull);

    await shop.says('delivered', total: 4);
    expect(orders.orderModel?.totalSize, 4);
  });

  test('a history the shop does not give says so until it is asked again',
      () async {
    orders.setIndex(0);
    await pumpEventQueue();
    await shop.refuses('ongoing');
    expect(orders.orderModel, isNull);
    expect(orders.isHistoryMissing, isTrue);

    unawaited(orders.getOrderList(1, 'ongoing', refresh: true));
    await pumpEventQueue();
    expect(orders.isHistoryMissing, isFalse);

    await shop.says('ongoing', total: 2);
    expect(orders.orderModel?.totalSize, 2);
  });

  test('a further page that did not come can be asked for once more', () async {
    orders.setIndex(0);
    await pumpEventQueue();
    await shop.says('ongoing', total: 12);

    final Future<bool> further = orders.getOrderList(2, 'ongoing');
    await pumpEventQueue();
    await shop.refuses('ongoing', page: 2);

    expect(await further, isFalse);
    expect(orders.orderModel?.totalSize, 12);
    expect(orders.isHistoryMissing, isFalse);
  });
}
