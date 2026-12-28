import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';

class _Shop extends Fake implements SearchProductServiceInterface {
  final asked = <String, Completer<ApiResponseModel>>{};
  final behind = <List<int>>[];

  /// The shop answers these without the page's number and size, which a list that goes on has.
  @override
  Future<ApiResponseModel> getProductsByIds(List<int> ids) async {
    behind.add(ids);

    return ApiResponseModel.withSuccess(
        Response(requestOptions: RequestOptions(), statusCode: 200, data: {
      'total_size': 1,
      'products': [
        {'id': 7, 'name': 'Aloe serum', 'unit_price': 25}
      ],
    }));
  }

  @override
  Future<ApiResponseModel> getSearchProductName(String name) =>
      (asked[name] = Completer()).future;

  void answer(String name, Map<int, String> products) =>
      asked[name]!.complete(ApiResponseModel.withSuccess(
          Response(requestOptions: RequestOptions(), statusCode: 200, data: {
        'products': [
          for (final one in products.entries) {'id': one.key, 'name': one.value}
        ]
      })));
}

/// The names under the search field belong to the letters that stand in it, and each leads to its own product.
void main() {
  test('names are of the last letters, whichever answer comes last', () async {
    final shop = _Shop();
    final search = SearchProductController(searchProductServiceInterface: shop);

    final first = search.namesLike('se');
    final second = search.namesLike('serum');
    shop.answer('serum', {7: 'Aloe serum'});
    expect(
        (await second).map((one) => (one.id, one.name)), [(7, 'Aloe serum')]);

    shop.answer('se', {1: 'Seven', 7: 'Aloe serum'});
    expect(await first, isEmpty);
  });

  test('the products behind the names come with their pictures and prices',
      () async {
    final shop = _Shop();
    final search = SearchProductController(searchProductServiceInterface: shop);

    final products = await search.productsBehind([7, 8]);
    expect(products.keys, [7]);
    expect(products[7]?.unitPrice, 25);

    await search.productsBehind(const []);
    expect(shop.behind, [
      [7, 8]
    ]);
  });

  test('nothing written asks nothing', () async {
    final shop = _Shop();
    expect(
        await SearchProductController(searchProductServiceInterface: shop)
            .namesLike(''),
        isEmpty);
    expect(shop.asked, isEmpty);
  });
}
