import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_offline_payment_screen.dart';

import 'app_screen_harness.dart';

class _Checkout extends Fake implements CheckoutServiceInterface {}

class _Shop extends Fake implements OrderDetailsServiceInterface {
  final List<Map<String, String>> written = [];

  @override
  Future<dynamic> duePaymentByOfflinePayment(
      int orderId, String paymentMethod, String? orderDueNote, String? methodId,
      {Map<String, String> written = const {}}) async {
    this.written.add({'method': '$methodId', ...written});
    return ApiResponseModel.withError('none');
  }
}

/// A customer who sent the money of an edited order writes which transfer it was, and the shop is told exactly that.
void main() {
  testWidgets('the shop is told which transfer paid what was owed',
      (tester) async {
    final shop = _Shop();
    final checkout = CheckoutController(checkoutServiceInterface: _Checkout())
      ..offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
        for (final (id, asked) in const [
          (4, ['reference_number']),
          (9, ['sender', 'transfer_number']),
        ])
          OfflineMethods.fromJson({
            'id': id,
            'method_name': 'Bank $id',
            'status': 1,
            'method_fields': const [],
            'method_informations': [
              for (final name in asked)
                {
                  'customer_input': name,
                  'customer_placeholder': name,
                  'is_required': 1,
                },
            ],
          }),
      ])
      ..setOfflinePaymentMethodSelectedIndex(0);

    await ScreenHarness.open(tester,
        screen: OrderOfflinePaymentScreen(
            payableAmount: 20, orderId: '7', callback: () {}),
        providers: [
          ChangeNotifierProvider.value(value: checkout),
          ChangeNotifierProvider(
              create: (_) =>
                  OrderDetailsController(orderDetailsServiceInterface: shop)),
        ]);

    await tester.tap(find.text('Bank 9'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Sami');
    await tester.enterText(find.byType(TextField).at(1), 'T-778899');
    await tester.tap(find.text(words('en', 'send_transfer')));
    await tester.pump();

    expect(shop.written, [
      {'method': '9', 'sender': 'Sami', 'transfer_number': 'T-778899'}
    ]);
  });
}
