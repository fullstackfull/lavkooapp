import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/domain/services/product_service_interface.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';

import 'app_screen_harness.dart';

class _Products extends Fake implements ProductServiceInterface {
  final List<(int, ProductType)> asked = [];

  @override
  Future<ApiResponseModel<T>> getProductModelByType<T>(
      {required int offset,
      required ProductType productType,
      required source}) async {
    asked.add((offset, productType));
    return answered({
      'total_size': 30,
      'limit': 10,
      'offset': offset,
      'products': <Map<String, dynamic>>[],
    }) as ApiResponseModel<T>;
  }
}

/// «عرض الكل» of the best sellers goes on with the best sellers when it is scrolled, not with the latest arrivals.
void main() {
  for (final type in [ProductType.bestSelling, ProductType.discountedProduct]) {
    test('the second page of $type is of $type', () async {
      final products = _Products();
      final controller =
          ProductController(productServiceInterface: products);

      await controller.getAllProductModelByType(offset: 2, type: type);

      expect(products.asked, [(2, type)]);
    });
  }
}
