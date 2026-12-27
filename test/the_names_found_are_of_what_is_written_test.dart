import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';

class _Shop extends Fake implements SearchProductServiceInterface {
  final asked = <String, Completer<ApiResponseModel>>{};

  @override
  Future<ApiResponseModel> getSearchProductName(String name) =>
      (asked[name] = Completer()).future;

  void answer(String name, Map<int, String> products) =>
      asked[name]!.complete(ApiResponseModel.withSuccess(Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'products': [
              for (final one in products.entries)
                {'id': one.key, 'name': one.value}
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
    expect(await second, ['Aloe serum']);

    shop.answer('se', {1: 'Seven', 7: 'Aloe serum'});
    expect(await first, isEmpty);
    expect(search.nameList, ['Aloe serum']);
    expect(search.idList, [7]);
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
