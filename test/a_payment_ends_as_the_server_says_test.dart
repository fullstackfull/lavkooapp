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
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/link.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:webview_flutter/webview_flutter.dart' show NavigationDecision;

import 'a_gateway_page.dart';
import 'app_screen_harness.dart';

const String _shop = AppConstants.baseUrl;
const String _started = '$_shop/payment/a-gateway/pay?payment_id=1';

const String _forAGuest =
    'look_for_the_message_about_your_order_before_you_pay_again';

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

    Future<void> open(WidgetTester tester,
        {bool fromWallet = false,
        String orderId = '',
        String token = '',
        List<int>? topUps,
        Map<int, String> before = const <int, String>{}}) async {
      server = _Server()..topUps = topUps;
      before.forEach((int order, String status) =>
          server.orders[order] = <String, dynamic>{'payment_status': status});
      page = GatewayPage.ofTheApp();
      checkout = CheckoutController(checkoutServiceInterface: _Checkout());
      final CouponController coupons = CouponController(couponRepo: _Coupons());
      final AuthController auth =
          AuthController(authServiceInterface: _Somebody(token));
      di.sl.registerSingleton<DioClient>(server);
      addTearDown(di.sl.unregister<DioClient>);
      addTearDown(checkout.dispose);
      await ScreenHarness.open(tester,
          screen: DigitalPaymentScreen(
              url: _started, fromWallet: fromWallet, orderId: orderId),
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

    for (final (String who, String token, bool fromWallet, String way)
        in const <(String, String, bool, String)>[
      ('a guest', '', false, _forAGuest),
      ('a customer', 'pass', false, 'look_at_your_orders_before_you_pay_again'),
      ('a wallet', 'pass', true, 'look_at_your_wallet_before_you_pay_again'),
    ]) {
      testWidgets(
          'sends $who to look first where the server ended it without money',
          (tester) async {
        await open(tester, token: token, fromWallet: fromWallet);
        await comeBack(tester, '$_shop/payment-fail?token=x');

        String word(String key) => languageFile('en')[key] as String;
        expect(find.text(word('the_payment_is_not_confirmed')), findsOneWidget);
        expect(
            find.text(
                '${word('as_far_as_we_know_the_payment_did_not_go_through')} '
                '${word(way)}'),
            findsOneWidget);
        expect(find.text(word('payment_failed')), findsNothing);
        expect(find.textContaining(word('your_payment_failed')), findsNothing);
      });
    }

    group('that the customer closed', () {
      Finder says(String key) => find.text(languageFile('en')[key] as String);

      Future<void> close(WidgetTester tester) async {
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pump(const Duration(milliseconds: 300));
      }

      Future<void> wait(WidgetTester tester) async {
        for (int second = 0; second < 6; second++) {
          await tester.pump(const Duration(seconds: 1));
        }
      }

      testWidgets('is asked about first, and says so meanwhile',
          (tester) async {
        await open(tester,
            token: 'pass', orderId: '7', before: <int, String>{7: 'unpaid'});
        await close(tester);
        expect(says('confirming_your_payment'), findsOneWidget);
        expect(says('payment_cancelled'), findsNothing);
        expect(server.asked, isNotEmpty);

        await wait(tester);
        expect(says('the_payment_is_not_confirmed'), findsOneWidget);
        expect(
            says('look_at_your_orders_before_you_pay_again'), findsOneWidget);
        expect(says('payment_cancelled'), findsNothing);
      });

      testWidgets('ends as paid where the order still to be paid is',
          (tester) async {
        await open(tester, orderId: '7', before: <int, String>{7: 'unpaid'});
        server.orders[7] = <String, dynamic>{'payment_status': 'paid'};
        await close(tester);
        await wait(tester);
        expect(find.byType(DigitalPaymentScreen), findsOneWidget);
        expect(says('the_payment_is_not_confirmed'), findsNothing);
        expect(says('payment_cancelled'), findsNothing);
      });

      testWidgets('finds the order the payment has made', (tester) async {
        await open(tester, token: 'pass', before: <int, String>{6: 'paid'});
        server.orders[8] = <String, dynamic>{'payment_status': 'paid'};
        await close(tester);
        await wait(tester);
        expect(checkout.placedOrder.numbers, <int>[8]);
      });

      testWidgets('takes no order from before for the one of this payment',
          (tester) async {
        await open(tester, token: 'pass', before: <int, String>{6: 'paid'});
        await close(tester);
        await wait(tester);
        expect(checkout.placedOrder.numbers, isEmpty);
        expect(says('the_payment_is_not_confirmed'), findsOneWidget);
      });

      for (final String order in const <String>['', '7']) {
        testWidgets(
            'sends a guest to the page that finds an order by its number${order.isEmpty ? '' : ', which it knows'}',
            (tester) async {
          await open(tester, orderId: order);
          await close(tester);
          await wait(tester);
          expect(says(_forAGuest), findsOneWidget);
          expect(
              says('look_at_your_orders_before_you_pay_again'), findsNothing);
          expect(says('payment_cancelled'), findsNothing);

          await tester.tap(says('track_order'));
          await wait(tester);
          expect(says(_forAGuest), findsNothing);
          expect(
              _router.routeInformationProvider.value.uri.toString(),
              order.isEmpty
                  ? RouterHelper.guestTrackOrderScreen
                  : '${RouterHelper.trackOrder}?order_id=$order');
        });
      }

      testWidgets('has no second way for a customer', (tester) async {
        await open(tester, token: 'pass');
        await close(tester);
        await wait(tester);
        expect(
            says('look_at_your_orders_before_you_pay_again'), findsOneWidget);
        expect(says('track_order'), findsNothing);
      });

      testWidgets('sends to the wallet where that was to be filled',
          (tester) async {
        await open(tester, fromWallet: true, topUps: <int>[4]);
        await close(tester);
        await wait(tester);
        expect(
            says('look_at_your_wallet_before_you_pay_again'), findsOneWidget);
      });

      testWidgets('may be left while it is asked about', (tester) async {
        await open(tester,
            token: 'pass', orderId: '7', before: <int, String>{7: 'unpaid'});
        await close(tester);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(says('look_at_your_orders_before_you_pay_again'), findsWidgets);
        await wait(tester);
      });
    });

    group('goes on in the app of a bank', () {
      const String shown =
          '$_shop/pay/attempt/4b6f0a52-7c1d-4e0e-9a57-2f6d0c8be913/back';
      const String bank = 'https://bank.example/pay/17';

      Future<List<Map<dynamic, dynamic>>> phone(WidgetTester tester,
          {required bool hasTheApp}) async {
        final _Phone phone = _Phone(hasTheApp: hasTheApp);
        final UrlLauncherPlatform before = UrlLauncherPlatform.instance;
        UrlLauncherPlatform.instance = phone;
        addTearDown(() => UrlLauncherPlatform.instance = before);
        return phone.asked;
      }

      Future<void> comeBackToTheApp(WidgetTester tester) async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        for (int second = 0; second < 5; second++) {
          await tester.pump(const Duration(seconds: 1));
        }
      }

      testWidgets('and the order that was paid there is thanked for',
          (tester) async {
        final asked = await phone(tester, hasTheApp: true);
        await open(tester, token: 'a-token', before: {6: 'paid'});
        page.standsOn(shown);
        expect(await page.goTo(bank), NavigationDecision.prevent);
        await tester.pump();
        expect(asked.single['url'], bank);
        expect(asked.single['mode'],
            PreferredLaunchMode.externalNonBrowserApplication);

        server.orders[7] = <String, dynamic>{'payment_status': 'paid'};
        await comeBackToTheApp(tester);
        expect(checkout.placedOrder.numbers, <int>[7]);
      });

      testWidgets('and stays on its page where nothing was paid',
          (tester) async {
        await phone(tester, hasTheApp: true);
        await open(tester, token: 'a-token', before: {6: 'paid'});
        page.standsOn(shown);
        await page.goTo(bank);
        await comeBackToTheApp(tester);

        expect(checkout.placedOrder.numbers, isEmpty);
        expect(find.byType(DigitalPaymentScreen), findsOneWidget);
        expect(await page.goTo('$_shop/payment/x'), NavigationDecision.navigate);
      });

      testWidgets('or reads the address here where the phone has no such app',
          (tester) async {
        await phone(tester, hasTheApp: false);
        await open(tester);
        page.standsOn(shown);
        await page.goTo(bank);
        await tester.pump();

        expect(page.opened, <String>[_started, bank]);
      });

      test('from the page of the shop alone', () {
        bool leads(String url, String from) =>
            PaymentReturn.leadsToAnApp(url, from: from, startedAt: _started);
        expect(leads(bank, shown), isTrue);
        expect(leads(bank, 'https://bank.example/login'), isFalse);
        expect(leads(bank, shown.replaceFirst('/back', '')), isFalse);
        expect(leads('$_shop/payment-success?token=x', shown), isFalse);
      });
    });

    testWidgets('is asked about where the server ended it, too',
        (tester) async {
      await open(tester, orderId: '7', before: <int, String>{7: 'unpaid'});
      server.orders[7] = <String, dynamic>{'payment_status': 'paid'};
      await comeBack(tester, '$_shop/payment-fail?token=x');
      expect(find.text(languageFile('en')['payment_failed'] as String),
          findsNothing);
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

late GoRouter _router;

/// The app's router: what the pages it leads to look like is not this file's business.
SingleChildWidget _wherever() {
  final GoRouter router = _router = GoRouter(routes: <RouteBase>[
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
    } else if (uri.startsWith(AppConstants.orderUri)) {
      return Response<dynamic>(
          requestOptions: request,
          statusCode: 200,
          data: <String, dynamic>{
            'orders': <Map<String, dynamic>>[
              for (final MapEntry<int, Map<String, dynamic>> order
                  in orders.entries)
                <String, dynamic>{'id': order.key, ...order.value}
            ]
          });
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

class _Phone extends UrlLauncherPlatform {
  _Phone({required this.hasTheApp});

  final bool hasTheApp;
  final List<Map<dynamic, dynamic>> asked = <Map<dynamic, dynamic>>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    asked.add(<String, dynamic>{'url': url, 'mode': options.mode});
    return hasTheApp;
  }
}

class _Checkout implements CheckoutServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Coupons implements CouponServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Somebody implements AuthServiceInterface {
  _Somebody(this.token);

  final String token;

  @override
  String getUserToken() => token;

  @override
  String? getGuestIdToken() => '5';

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
