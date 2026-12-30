import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
// ignore: implementation_imports
import 'package:go_router/src/misc/inherited_router.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_return.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/domain/services/whether_it_is_paid.dart';
import 'package:syriapharmacy/features/checkout/screens/digital_payment_order_place_screen.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:webview_flutter/webview_flutter.dart' show NavigationDecision;

import 'a_gateway_page.dart';
import 'app_screen_harness.dart';

const String _shop = AppConstants.baseUrl;
const String _started = '$_shop/payment/a-gateway/pay?payment_id=1';

String _paid(List<int> orders, {int newUser = 0}) =>
    '$_shop/payment-success?token=a-token&new_user=$newUser'
    '&order_ids=${base64Encode(utf8.encode(jsonEncode(orders)))}';

void main() {
  PaymentReturn? back(String url) => PaymentReturn.of(url, startedAt: _started);

  group('the customer is back', () {
    test('on the pages the server ends a payment with, and on no other', () {
      expect(back(_paid(<int>[7, 8]))!.orders, '[7,8]');
      expect(back(_paid(<int>[7]))!.isUnpaid, isFalse);
      expect(back(_paid(<int>[], newUser: 1))!.isNewUser, isTrue);
      expect(back('$_shop/payment-fail?token=x')!.isUnpaid, isTrue);
      expect(back('$_shop/web-payment?flag=cancel&&token=x')!.isUnpaid, isTrue);
      expect(
          back('$_shop/web-payment?flag=success&&token=x')!.isUnpaid, isFalse);

      for (final String url in <String>[
        'https://bank.example/3ds?back=$_shop/payment-success&token=x',
        'https://bank.example/payment-success?token=x&r=$_shop',
        '$_shop.example/payment-success?token=x',
        '$_shop/payment/a-gateway/cancel?payment_id=1',
        '$_shop/payment/a-gateway/callback?status=success&token=x',
        '$_shop/products?name=payment-success&token=x',
        '$_shop/payment/bnpl/return?status=failed',
      ]) {
        expect(back(url), isNull, reason: url);
      }
    });

    test('also on the server that started the payment under another name', () {
      expect(
          PaymentReturn.of('https://pay.shop.example/payment-success',
              startedAt: 'https://pay.shop.example/payment/x/pay'),
          isNotNull);
    });
  });

  group('the page of the payment', () {
    late _Server server;
    late GatewayPage page;
    late CheckoutController checkout;

    Future<void> open(WidgetTester tester, {bool fromWallet = false}) async {
      server = _Server();
      page = GatewayPage.ofTheApp();
      checkout = CheckoutController(checkoutServiceInterface: _Checkout());
      final CouponController coupons = CouponController(couponRepo: _Coupons());
      final AuthController auth =
          AuthController(authServiceInterface: _Guest());
      di.sl.registerSingleton<DioClient>(server);
      addTearDown(di.sl.unregister<DioClient>);
      addTearDown(checkout.dispose);
      await ScreenHarness.open(tester,
          screen: DigitalPaymentScreen(url: _started, fromWallet: fromWallet),
          providers: <SingleChildWidget>[
            _wherever(),
            ChangeNotifierProvider<CheckoutController>.value(value: checkout),
            ChangeNotifierProvider<CouponController>.value(value: coupons),
            ChangeNotifierProvider<AuthController>.value(value: auth),
          ]);
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> comeBack(WidgetTester tester, String url) async {
      expect(await page.goTo(url), NavigationDecision.prevent);
      for (int second = 0; second < 20; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    testWidgets('lets the bank ask what it has to ask', (tester) async {
      await open(tester);
      for (final String url in <String>[
        'https://bank.example/3ds/fail-over?token=success',
        'https://acs.bank.example/challenge?return=$_shop&cancel=1',
        '$_shop/payment/a-gateway/cancel?payment_id=1',
      ]) {
        expect(await page.goTo(url), NavigationDecision.navigate, reason: url);
      }
      expect(server.asked, isEmpty);
    });

    testWidgets('thanks for an order that is there and paid', (tester) async {
      await open(tester);
      server.orders[7] = <String, dynamic>{'payment_status': 'paid'};
      await comeBack(tester, _paid(<int>[7]));

      expect(checkout.placedOrder.numbers, <int>[7]);
    });

    testWidgets('asks again while the order is still being paid',
        (tester) async {
      await open(tester);
      server.orders[7] = <String, dynamic>{'payment_status': 'unpaid'};
      expect(await page.goTo(_paid(<int>[7])), NavigationDecision.prevent);
      await tester.pump(const Duration(milliseconds: 500));
      expect(checkout.placedOrder.numbers, isEmpty);

      server.orders[7] = <String, dynamic>{'payment_status': 'paid'};
      for (int second = 0; second < 10; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(checkout.placedOrder.numbers, <int>[7]);
    });

    for (final (String what, String url) in <(String, String)>[
      ('an order the server does not know', _paid(<int>[7])),
      ('a payment without an order', _paid(<int>[])),
    ]) {
      testWidgets('says neither paid nor failed for $what', (tester) async {
        await open(tester);
        await comeBack(tester, url);

        expect(checkout.placedOrder.numbers, isEmpty);
        expect(
            find.text(languageFile('en')['confirming_your_payment'] as String),
            findsWidgets);
        expect(find.text(languageFile('en')['payment_failed'] as String),
            findsNothing);
      });
    }

    testWidgets('says failed where the server ended it without money',
        (tester) async {
      await open(tester);
      await comeBack(tester, '$_shop/payment-fail?token=x');

      expect(find.text(languageFile('en')['payment_failed'] as String),
          findsOneWidget);
    });
  });

  test('a top-up is there when the wallet has a newer one than before',
      () async {
    final _Server server = _Server();
    final WhetherItIsPaid ask =
        WhetherItIsPaid(dioClient: server, waits: const <Duration>[]);

    expect(await ask.lastTopUp(), isNull);
    server.topUps = <int>[];
    expect(await ask.lastTopUp(), 0);
    server.topUps = <int>[4, 9];
    expect(await ask.lastTopUp(), 9);

    expect(await ask.isTheTopUp(before: 9), isFalse);
    expect(await ask.isTheTopUp(before: 4), isTrue);
    expect(await ask.isTheTopUp(before: null), isFalse);
  });
}

/// The app's router: where the page leaves to is not this file's business.
SingleChildWidget _wherever() {
  final GoRouter router = GoRouter(routes: <RouteBase>[
    GoRoute(
        path: '/:anywhere(.*)', builder: (_, __) => const SizedBox.shrink()),
  ]);
  addTearDown(router.dispose);

  return SingleChildBuilder(
      builder: (_, Widget? app) =>
          InheritedGoRouter(goRouter: router, child: app!));
}

class _Server implements DioClient {
  final List<String> asked = <String>[];
  final Map<int, Map<String, dynamic>> orders = <int, Map<String, dynamic>>{};
  List<int>? topUps;

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    asked.add(uri);
    final RequestOptions request = RequestOptions(path: uri);
    if (uri.startsWith(AppConstants.getOrderFromOrderId)) {
      final int number = int.parse(Uri.parse(uri).queryParameters['order_id']!);
      if (orders[number] case final Map<String, dynamic> order?) {
        return Response<dynamic>(
            requestOptions: request,
            statusCode: 200,
            data: <String, dynamic>{'id': number, ...order});
      }
    } else if (topUps case final List<int> rows?) {
      return Response<dynamic>(
          requestOptions: request,
          statusCode: 200,
          data: <String, dynamic>{
            'wallet_transaction_list': <Map<String, dynamic>>[
              for (final int id in rows) <String, dynamic>{'id': id}
            ]
          });
    }
    throw DioException(
        requestOptions: request,
        response: Response<dynamic>(
            requestOptions: request,
            statusCode: 404,
            data: <String, dynamic>{'errors': <dynamic>[]}),
        type: DioExceptionType.badResponse);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Checkout implements CheckoutServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Coupons implements CouponServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Guest implements AuthServiceInterface {
  @override
  String getUserToken() => '';

  @override
  String? getGuestIdToken() => '5';

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
