import 'dart:typed_data';

import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
// ignore: implementation_imports
import 'package:go_router/src/misc/inherited_router.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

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

  /// What the shop answers when it is asked for the basket, and null where it does not answer.
  List<CartModel>? atTheShop;
  int timesAsked = 0;

  @override
  Future<ApiResponseModel> getCartData(BuildContext context,
      {bool reload = true, String? couponCode}) async {
    timesAsked++;
    if (atTheShop case final List<CartModel> lines) {
      cartList = lines;
      return ApiResponseModel.withSuccess(
          Response<Object>(requestOptions: RequestOptions(), statusCode: 200));
    }
    return ApiResponseModel.withError('nobody', unanswered: true);
  }

  static CartModel _line(int id, {int pieces = 1}) =>
      CartModel.fromJson(<String, dynamic>{
        'id': id,
        'is_checked': 1,
        'quantity': pieces,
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
  late GoRouter router;

  Future<void> open(WidgetTester tester, {bool asAGuest = false}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (!asAGuest) AppConstants.userLoginToken: 'pass',
    });
    final SharedPreferences settings = await SharedPreferences.getInstance();
    server = _Server();
    router = GoRouter(routes: <RouteBase>[
      GoRoute(path: '/:anywhere(.*)', builder: (_, __) => const SizedBox())
    ]);
    addTearDown(router.dispose);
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
          SingleChildBuilder(
              builder: (_, Widget? below) =>
                  InheritedGoRouter(goRouter: router, child: below!)),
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
      {bool offline = false,
      bool wallet = false,
      String address = '12'}) async {
    server.answer = answer;
    String? said;
    await tester.runAsync(() => checkout.placeOrder(
        callback: (bool _, String message, String __, bool ___) =>
            said = message,
        addressID: address,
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
      final String said = words('en', 'order_could_not_be_confirmed');
      for (final (bool offline, bool wallet) in const <(bool, bool)>[
        (false, false),
        (true, false),
        (false, true),
      ]) {
        await open(tester);
        for (int time = 0; time < 2; time++) {
          expect(
              await press(tester, one.value, offline: offline, wallet: wallet),
              said);
        }
        expect(server.keys, hasLength(2));
        expect(server.keys.toSet(), hasLength(1));
        expect(basket.timesAsked, 0);
      }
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

  final _Answer lost = unclear['a bad gateway']!;
  final String notConfirmed = words('en', 'order_could_not_be_confirmed');
  const _Answer taken = (200, _json, '{"order_ids":[100027]}');

  group('an order that was changed after an unclear answer', () {
    testWidgets('and shares no line with the earlier one is a new order',
        (tester) async {
      await open(tester);
      await press(tester, lost);
      basket.cartList = <CartModel>[_Basket._line(33)];
      await press(tester, taken);
      expect(server.keys.toSet(), hasLength(2));
      expect(basket.timesAsked, 0);
    });

    for (final MapEntry<String, List<CartModel>> changed
        in <String, List<CartModel>>{
      'with one line more': <CartModel>[
        _Basket._line(31),
        _Basket._line(32),
        _Basket._line(33)
      ],
      'with one line less': <CartModel>[_Basket._line(32)],
      'with more pieces of a line': <CartModel>[
        _Basket._line(31, pieces: 2),
        _Basket._line(32)
      ],
    }.entries) {
      testWidgets(
          '${changed.key} is a new order while the goods are still there',
          (tester) async {
        await open(tester);
        await press(tester, lost);
        basket.cartList = basket.atTheShop = changed.value;
        expect(await press(tester, taken), contains('100027'));
        expect(basket.timesAsked, 1);
        expect(server.keys.toSet(), hasLength(2),
            reason: 'under the old key the shop answers with the old order');
      });
    }

    testWidgets('to go to another address is a new order too', (tester) async {
      await open(tester);
      await press(tester, lost);
      basket.atTheShop = basket.cartList;
      await press(tester, taken, address: '13');
      expect(basket.timesAsked, 1);
      expect(server.keys.toSet(), hasLength(2));
    });

    testWidgets('is not sent where the shop has taken the earlier one',
        (tester) async {
      await open(tester);
      await press(tester, lost);
      basket.cartList = <CartModel>[
        _Basket._line(31),
        _Basket._line(32),
        _Basket._line(33)
      ];
      basket.atTheShop = <CartModel>[_Basket._line(33)];
      expect(await press(tester, taken), notConfirmed);
      expect(server.keys, hasLength(1));

      // What is left was looked at again: it is ordered for itself, and that is what is said to be taken.
      expect(await press(tester, taken), contains('100027'));
      expect(server.keys.toSet(), hasLength(2));
    });

    testWidgets('waits while the shop does not say what is in the basket',
        (tester) async {
      await open(tester);
      await press(tester, lost);
      final List<CartModel> before = basket.cartList;
      basket.cartList = <CartModel>[...before, _Basket._line(33)];
      expect(await press(tester, taken), notConfirmed);
      expect(server.keys, hasLength(1));

      // The earlier one, put together again, is still the earlier one.
      basket.cartList = before;
      await press(tester, taken);
      expect(server.keys, hasLength(2));
      expect(server.keys.toSet(), hasLength(1));
    });
  });

  for (final (String way, bool offline) in const <(String, bool)>[
    ('on delivery', false),
    ('by transfer', true),
  ]) {
    testWidgets('a guest who pays $way is sent to the message about the order',
        (tester) async {
      await open(tester, asAGuest: true);
      expect(await press(tester, lost, offline: offline), isNull,
          reason: 'a guest has no list of orders to look in');
      expect(
          find.text(words('en', 'the_order_is_not_confirmed')), findsOneWidget);
      expect(
          find.text(words('en',
              'look_for_the_message_about_your_order_before_you_pay_again')),
          findsOneWidget);

      await tester.tap(find.text(words('en', 'track_order')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(router.routeInformationProvider.value.uri.path,
          RouterHelper.guestTrackOrderScreen);
      expect(
          find.text(words('en', 'the_order_is_not_confirmed')), findsNothing);
    });
  }
}
