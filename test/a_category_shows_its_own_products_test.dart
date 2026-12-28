import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/domain/services/product_service_interface.dart';

import 'app_screen_harness.dart';

class _AnswersLater extends Fake implements ProductServiceInterface {
  final Map<int, Completer<dynamic>> asked = {};

  @override
  Future getBrandOrCategoryProductList(
          {required bool isBrand,
          required int id,
          String searchProduct = '',
          required int offset}) =>
      (asked[id] = Completer<dynamic>()).future;
}

/// The page of the categories and the page of one of them, or of a brand, read the one list. Whoever steps quickly from one to the next
/// is answered out of order.
void main() {
  test('a list holds the products of the category that was asked for last',
      () async {
    final server = _AnswersLater();
    final controller = ProductController(productServiceInterface: server);
    Object shelfOf(String name) => answered(<String, dynamic>{
          'total_size': 1,
          'limit': 10,
          'offset': 1,
          'products': <Map<String, dynamic>>[
            {'id': 1, 'name': name}
          ],
        });

    unawaited(controller.initBrandOrCategoryProductList(
        isBrand: false, id: 1, offset: 1));
    unawaited(controller.initBrandOrCategoryProductList(
        isBrand: false, id: 2, offset: 1));
    expect(controller.isShelfOf(isBrand: false, id: 1), isFalse);
    expect(controller.isShelfOf(isBrand: true, id: 2), isFalse);
    expect(controller.isShelfOf(isBrand: false, id: 2), isTrue);

    server.asked[2]!.complete(shelfOf('Serum'));
    await pumpEventQueue();
    server.asked[1]!.complete(shelfOf('Brush'));
    await pumpEventQueue();
    expect(
        controller.brandOrCategoryProductList?.products?.single.name, 'Serum');
  });
}
