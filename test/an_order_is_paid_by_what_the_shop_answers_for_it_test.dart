import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/widgets/open_payment_notice.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service_interface.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

import 'app_screen_harness.dart';

class _Till implements CheckoutServiceInterface {
  Map<String, dynamic> told = const <String, dynamic>{};
  final List<String?> askedFor = [];

  @override
  Future<dynamic> waysToPay(
      {String? addressId,
      String? couponCode,
      String? orderId,
      bool isForTheWallet = false}) async {
    askedFor.add(orderId);
    return answered(told);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Orders implements OrderDetailsServiceInterface {
  final List<(String, String?)> started = [];

  @override
  Future<dynamic> duePaymentByDigitalPayment(int orderId, String paymentMethod,
      String? guestId, String? orderDuePaymentNote, String? currencyCode,
      {String? paymentSeen}) async {
    started.add((paymentMethod, paymentSeen));
    return ApiResponseModel<Response<dynamic>>.withError('no',
        responseValue: Response<dynamic>(
            requestOptions: RequestOptions(), statusCode: 403));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Door implements AuthServiceInterface {
  @override
  bool isLoggedIn() => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Profile implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

/// What an edited order still owes is paid by what the shop answers for that order, and not twice.
void main() {
  Map<String, dynamic> way(String key) => <String, dynamic>{
        'key_name': key,
        'additional_datas': <String, dynamic>{
          'gateway_title': 'The $key',
          'gateway_image': '',
        },
      };

  late _Till till;
  late _Orders orders;

  Future<void> open(WidgetTester tester, Map<String, dynamic>? told) async {
    till = _Till()..told = told ?? const <String, dynamic>{};
    orders = _Orders();
    await ScreenHarness.open(tester,
        config: shopConfig()
          ..digitalPayment = true
          ..cashOnDelivery = true
          ..asksForTheWaysToPay = told != null
          ..paymentMethods = <PaymentMethods>[
            PaymentMethods.fromJson(way('old_pay')),
          ],
        screen: const Scaffold(
            body: OrderPaymentMethodBottomSheetWidget(
                onlyDigital: false, orderId: '4217', payableAmount: 20)),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider.value(
              value: CheckoutController(checkoutServiceInterface: till)),
          ChangeNotifierProvider.value(
              value:
                  OrderDetailsController(orderDetailsServiceInterface: orders)),
          ChangeNotifierProvider.value(
              value: AuthController(authServiceInterface: _Door())),
          ChangeNotifierProvider.value(
              value: ProfileController(profileServiceInterface: _Profile())),
        ]);
    await tester.pump();
  }

  testWidgets('an old server is not asked, and its lists stand',
      (WidgetTester tester) async {
    await open(tester, null);

    expect(till.askedFor, isEmpty);
    expect(find.text('The old_pay'), findsOneWidget);
    expect(find.text(words('en', 'cash_on_delivery')), findsOneWidget);
  });

  testWidgets('its ways stand there, and the start says what was seen',
      (WidgetTester tester) async {
    await open(tester, <String, dynamic>{
      'seen': 'ZZ:ZZD:20.000',
      'methods': [way('zigzag_pay')],
      'in_order': ['zigzag_pay'],
    });

    expect(till.askedFor, ['4217']);
    expect(find.text('The old_pay'), findsNothing);
    expect(find.text(words('en', 'cash_on_delivery')), findsNothing);
    await tester.tap(find.text('The zigzag_pay'));
    await tester.pump();
    await tester.tap(find.byType(CustomButton).last);
    await tester.pump(const Duration(milliseconds: 100));

    expect(orders.started, [('zigzag_pay', 'ZZ:ZZD:20.000')]);
    expect(till.askedFor, hasLength(2),
        reason: 'a start that came to nothing asks anew');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('no way to pay is said', (WidgetTester tester) async {
    await open(tester,
        <String, dynamic>{'methods': <dynamic>[], 'in_order': <String>[]});

    expect(find.text(words('en', 'no_payment_method_available_right_now')),
        findsOneWidget);
  });

  testWidgets('an order whose payment is undecided is waited for',
      (WidgetTester tester) async {
    await open(tester, <String, dynamic>{
      'methods': <dynamic>[],
      'in_order': <String>[],
      'is_being_paid': true,
      'open_payment': <String, dynamic>{
        'payment_id': 'p-1',
        'amount': '20.000',
        'currency': 'ZZD',
      },
    });

    expect(find.byType(OpenPaymentNotice), findsOneWidget);
    await tester.tap(find.byType(CustomButton).last);
    await tester.pump();
    expect(orders.started, isEmpty);
  });
}
