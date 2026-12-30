import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';

import 'app_screen_harness.dart';

/// The round button of a card asks the shop for the whole product first. Without a connection it told the customer that there was no
/// such product, over the word that had just said what was wrong.
void main() {
  for (final (what, answer, word)
      in <(String, ApiResponseModel<dynamic>, String)>[
    (
      'a shop that is not reached',
      ApiResponseModel<dynamic>.withError(
          words('en', 'no_internet_connection')),
      'no_internet_connection'
    ),
    (
      'a product the shop has no more',
      answered(<String, dynamic>{}),
      'product_not_found'
    ),
    (
      'a shop that says nothing of it',
      ApiResponseModel<dynamic>.withError(''),
      'product_not_found'
    ),
  ]) {
    testWidgets('$what is told as that and nothing else', (tester) async {
      await ScreenHarness.open(tester,
          screen: Scaffold(
              body: OrderRoundButton(
                  product: Product(id: 7, slug: 'lip'), photo: GlobalKey())),
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<CartController>(
                create: (_) => CartController(cartServiceInterface: null)),
            ChangeNotifierProvider<ProductDetailsController>(
                create: (_) => ProductDetailsController(
                    productDetailsServiceInterface: _Shop(answer))),
          ]);

      await tester.tap(find.byType(OrderRoundButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      for (final each in <String>[
        'no_internet_connection',
        'product_not_found'
      ]) {
        expect(find.text(words('en', each)),
            each == word ? findsOneWidget : findsNothing);
      }
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
    });
  }
}

class _Shop extends Fake implements ProductDetailsServiceInterface {
  _Shop(this.answer);

  final ApiResponseModel<dynamic> answer;

  @override
  Future<dynamic> get(String productID) async => answer;
}
