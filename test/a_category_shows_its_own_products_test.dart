import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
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

/// The page of a department has one list for the department and every part of it. Whoever steps quickly from one door to the next is answered
/// out of order.
void main() {
  test('a list holds the products of the department that was asked for last',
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
    var department = 1;
    final found = NarrowedProducts((words, _, offset) => controller.productsOf(
        isBrand: false, id: department, words: words, offset: offset));

    unawaited(found.askFor());
    department = 2;
    unawaited(found.askFor());
    expect(found.isAsking, isTrue);
    expect(found.hasCome, isFalse);

    server.asked[2]!.complete(shelfOf('Serum'));
    await pumpEventQueue();
    expect(found.isAsking, isFalse);
    server.asked[1]!.complete(shelfOf('Brush'));
    await pumpEventQueue();
    expect(found.products.single.name, 'Serum');
  });
}
