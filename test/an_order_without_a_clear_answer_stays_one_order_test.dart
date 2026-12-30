import 'dart:typed_data';

import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';

import 'app_screen_harness.dart';

typedef _Answer = (int status, String type, String body);

const String _json = Headers.jsonContentType;
const String _page = 'text/html; charset=UTF-8';

class _Server implements HttpClientAdapter {
  late _Answer answer;
  final List<Object?> keys = <Object?>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.headers['Idempotency-Key'] case final Object key) keys.add(key);

    return ResponseBody.fromString(answer.$3, answer.$1,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>[answer.$2],
        });
  }

  @override
  void close({bool force = false}) {}
}

class _Basket extends ChangeNotifier implements CartController {
  @override
  List<CartModel> cartList = <CartModel>[_line(31), _line(32)];

  static CartModel _line(int id) => CartModel.fromJson(<String, dynamic>{
        'id': id,
        'is_checked': 1,
        'quantity': 1,
        'product_id': id,
        'seller_id': 1,
        'price': 10.0,
        'discount': 0,
        'tax': 0,
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The shop answers a second try of an order with the first one as long as both carry one key. Orders go through the app's own controller,
/// service, repository and client.
void main() {
  late _Server server;
  late CheckoutController checkout;
  late _Basket basket;

  Future<void> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences settings = await SharedPreferences.getInstance();
    server = _Server();
    basket = _Basket();
    final DioClient client = DioClient(
        'https://shop.test', Dio()..httpClientAdapter = server,
        loggingInterceptor: LoggingInterceptor(), sharedPreferences: settings);
    checkout = CheckoutController(
        checkoutServiceInterface: CheckoutService(
            checkoutRepositoryInterface:
                CheckoutRepository(dioClient: client)));
    await ScreenHarness.open(tester,
        screen: const Scaffold(),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<SplashController>.value(
              value: SplashWithConfig(shopConfig())),
          ChangeNotifierProvider<CartController>.value(value: basket),
          ChangeNotifierProvider<AuthController>.value(
              value: AuthController(
                  authServiceInterface: AuthService(
                      authRepoInterface: AuthRepository(
                          dioClient: client, sharedPreferences: settings)))),
        ]);
  }

  /// What the page of the checkout is given to say, and nothing where the refusal is said in the shop's words.
  Future<String?> press(WidgetTester tester, _Answer answer,
      {bool offline = false, bool wallet = false}) async {
    server.answer = answer;
    String? said;
    await tester.runAsync(() => checkout.placeOrder(
        callback: (bool _, String message, String __, bool ___) =>
            said = message,
        addressID: '12',
        isfOffline: offline,
        wallet: wallet));
    await tester.pump(const Duration(seconds: 5));

    return said;
  }

  const Map<String, _Answer> unclear = <String, _Answer>{
    'a request given up on': (408, _json, '{"message":"Request timeout"}'),
    'a failure of the server': (500, _json, '{"message":"Server Error"}'),
    'a bad gateway': (502, _page, '<html>Bad gateway</html>'),
    'a shop that is away': (503, _json, '{"message":"Service Unavailable"}'),
    'a gateway that waited': (504, _page, '<html>Gateway timeout</html>'),
    'a guard that waited': (524, _json, '{"status":524}'),
    'a page in place of an answer': (200, _page, '<html>One moment</html>'),
    'half an answer': (200, _json, '{"order_i'),
    'an empty answer': (200, _json, ''),
    'a page that refuses': (403, _page, '<html>Blocked</html>'),
    'the plain words of a guard': (403, 'text/plain', 'error code: 1020'),
  };
  for (final MapEntry<String, _Answer> one in unclear.entries) {
    testWidgets('${one.key} leaves the next try the same order',
        (tester) async {
      await open(tester);
      final String said = words('en', 'order_could_not_be_confirmed');
      expect(await press(tester, one.value), said);
      expect(await press(tester, one.value, wallet: true), said);
      expect(await press(tester, one.value, offline: true), said);
      expect(server.keys, hasLength(3));
      expect(server.keys.toSet(), hasLength(1));
    });
  }

  const Map<String, _Answer> clear = <String, _Answer>{
    'a refusal with its reasons': (
      403,
      _json,
      '{"errors":[{"code":"x","message":"No"}]}'
    ),
    'a refusal in bare words': (403, _json, '"The coupon has ended"'),
    'a refusal that comes with a 200': (200, _json, '{"message":"No address"}'),
    'a form that is not in order': (422, _json, '{"message":"Wrong"}'),
  };
  for (final MapEntry<String, _Answer> one in clear.entries) {
    testWidgets('${one.key} ends the attempt', (tester) async {
      await open(tester);
      expect(await press(tester, one.value), isNull);
      await press(tester, one.value);
      expect(server.keys.toSet(), hasLength(2));
    });
  }

  testWidgets('a basket of other goods is another order', (tester) async {
    await open(tester);
    final _Answer lost = unclear['a bad gateway']!;
    await press(tester, lost);
    basket.cartList = <CartModel>[_Basket._line(32), _Basket._line(33)];
    await press(tester, lost);
    expect(server.keys.toSet(), hasLength(1),
        reason: 'the shop would have taken line 32 away with the order');

    basket.cartList = <CartModel>[_Basket._line(34)];
    await press(tester, lost);
    expect(server.keys.toSet(), hasLength(2));
  });
}
