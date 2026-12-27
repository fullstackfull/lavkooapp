import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';

import 'app_screen_harness.dart';

class _NothingInIt extends Fake implements ProductDetailsServiceInterface {
  @override
  Future<dynamic> get(String productID) async => answered(<String, dynamic>{});
}

/// A link to a product that was taken off sale, or is sold in another market only. The page stops waiting and says there is no such product.
void main() {
  testWidgets('an answer with no product in it ends the waiting',
      (tester) async {
    await tester.pumpWidget(const SizedBox());
    final controller = ProductDetailsController(
        productDetailsServiceInterface: _NothingInIt());

    await controller.getProductDetails(
        tester.element(find.byType(SizedBox)), '1', 'a-product-that-is-gone');

    expect(controller.isDetails, isFalse);
    expect(controller.productDetailsModel, isNull);
  });
}
