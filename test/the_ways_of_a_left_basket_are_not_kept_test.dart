import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';

class _Cart extends ChangeNotifier implements CartController {
  @override
  void getCartDataLoaded() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Shop extends Fake implements ShippingServiceInterface {
  final List<Completer<ApiResponseModel>> asked = [];

  @override
  Future<dynamic> getChosenShippingMethod() async => _answer([]);

  @override
  Future<dynamic> getShippingMethod(int? sellerId, String? type) {
    asked.add(Completer());
    return asked.last.future;
  }
}

ApiResponseModel _answer(Object data) => ApiResponseModel.withSuccess(
    Response(requestOptions: RequestOptions(), statusCode: 200, data: data));

final _aWay = _answer([
  {'id': 2, 'title': 'Standard delivery', 'cost': 18.0, 'duration': '2 to 4'}
]);

void main() {
  testWidgets(
      'an answer about the basket of a storefront that was left is dropped without a word',
      (tester) async {
    final shop = _Shop();
    final change = StorefrontChangeNotifier(
        clearHttpCache: (_) async {},
        clearLocalCache: (_) async {},
        isSignedIn: () => true);
    final shipping = ShippingController(
        shippingServiceInterface: shop, storefrontChangeNotifier: change);
    late BuildContext here;
    await tester.pumpWidget(ChangeNotifierProvider<CartController>(
        create: (_) => _Cart(),
        child: Builder(builder: (context) {
          here = context;
          return const SizedBox();
        })));

    final left = shipping.getAdminShippingMethodList(here);
    await tester.pump();
    await shipping.onStorefrontChanged(const StorefrontChange(
        previous: StorefrontCountry.saudiArabia,
        current: StorefrontCountry.kuwait,
        signedIn: true));
    shop.asked.single.complete(_aWay);
    await left;

    expect(shipping.shippingList, isNull);
    expect(shipping.isLoading, isFalse);

    final again = shipping.getAdminShippingMethodList(here);
    await tester.pump();
    shop.asked.last.complete(_aWay);
    await again;

    expect(shipping.shippingList!.single.shippingMethodList, hasLength(1));
    expect(shipping.isLoading, isFalse);
  });
}
