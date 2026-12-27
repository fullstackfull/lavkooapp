import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/widgets/shipping_details_widget.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/tracking/screens/tracking_result_screen.dart';
import 'package:flutter/material.dart';

import 'a_shop_of_fakes.dart';
import 'app_screen_harness.dart';

class _Shop extends Fake implements OrderDetailsServiceInterface {
  _Shop(this.paid);

  final String paid;

  @override
  Future<dynamic> getTrackOrderDetailsId(String orderId) async =>
      ApiResponseModel.withError('not found');

  @override
  Future<dynamic> trackOrder(String orderId, String phoneNumber) async =>
      ApiResponseModel.withSuccess(Response<dynamic>(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: [
            {
              'id': 3,
              'order_id': 7,
              'price': 10,
              'tax': 0,
              'discount': 0,
              'qty': 1,
              'payment_status': paid,
              'product_details': {
                'id': 5,
                'name': 'A guide',
                'product_type': 'digital',
                'digital_product_type': 'ready_product',
              },
              'order': {
                'is_shipping_free': 0,
                'order_status': 'confirmed',
                'shipping_address_data': null,
                'billing_address_data': {'phone': '+966500000000'},
              },
            }
          ]));
}

class _Checkout implements CheckoutServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(
      ApiResponseModel.withError('nothing is asked in this test'));
}

class _SignedIn extends LooseAuthService {
  @override
  bool isLoggedIn() => true;
}

class _Addresses extends Fake implements AddressServiceInterface {}

void main() {
  Future<OrderDetailsController> track(WidgetTester tester, String paid) async {
    final tracking =
        OrderDetailsController(orderDetailsServiceInterface: _Shop(paid));
    await tracking.trackOrder(orderId: '7', phoneNumber: '+966500000000');
    await ScreenHarness.open(tester,
        screen: const TrackingResultScreen(orderID: '7'),
        providers: [
          ChangeNotifierProvider.value(value: tracking),
          ChangeNotifierProvider(
              create: (_) =>
                  AuthController(authServiceInterface: LooseAuthService())),
        ]);
    await tester.pumpAndSettle();

    return tracking;
  }

  testWidgets('a buyer without an account is offered the file that is paid for',
      (tester) async {
    final tracking = await track(tester, 'paid');

    expect(find.text(words('en', 'download')), findsOneWidget);
    expect(tracking.orderDetails!.single.order!.phone, '+966500000000');
  });

  testWidgets('and not one that is not', (tester) async {
    await track(tester, 'unpaid');

    expect(find.text(words('en', 'download')), findsNothing);
  });

  test('a code is waited for only when the shop has sent one', () {
    expect(
        OrderDetailsController.secondsOfACode(
            {'status': 1, 'time_count_in_second': 60}),
        60);
    expect(
        OrderDetailsController.secondsOfACode(
            {'status': 0, 'message': 'The order is not paid for'}),
        isNull);
  });

  group('an order that ships nothing', () {
    Future<CheckoutController> checkout(WidgetTester tester,
        {required bool hasPhysical, required bool billing}) async {
      final checkout =
          CheckoutController(checkoutServiceInterface: _Checkout());
      await ScreenHarness.open(tester,
          screen: Scaffold(
              body: ShippingDetailsWidget(
                  hasPhysical: hasPhysical,
                  billingAddress: billing,
                  passwordFormKey: GlobalKey<FormState>())),
          providers: [
            ChangeNotifierProvider.value(value: checkout),
            ChangeNotifierProvider(
                create: (_) =>
                    AuthController(authServiceInterface: _SignedIn())),
            ChangeNotifierProvider(
                create: (_) =>
                    AddressController(addressServiceInterface: _Addresses())),
          ]);
      await tester.pump();

      return checkout;
    }

    testWidgets('is asked for the address of its bill', (tester) async {
      final open = await checkout(tester, hasPhysical: false, billing: true);

      expect(
          find.text(words('en', 'select_a_billing_address')), findsOneWidget);
      expect(open.addressOfTheBill, isNull);
      open.setBillingAddressIndex(1);
      expect(open.addressOfTheBill, 1);
    });

    testWidgets('and any other for where it goes', (tester) async {
      await checkout(tester, hasPhysical: true, billing: true);

      expect(find.text(words('en', 'select_a_billing_address')), findsNothing);
      expect(find.text(words('en', 'please_set_your_delivery_info')),
          findsOneWidget);
    });
  });
}
