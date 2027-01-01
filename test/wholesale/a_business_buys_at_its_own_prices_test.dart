import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/wholesale/domain/wholesale_repository.dart';
import 'package:syriapharmacy/features/wholesale/domain/wholesale_standing.dart';
import 'package:syriapharmacy/features/wholesale/screens/wholesale_screen.dart';
import 'package:syriapharmacy/features/wholesale/widgets/wholesale_prices.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';

const _steps = {
  'prices': [
    {'variant': '', 'from': 1, 'price': 80},
    {'variant': '', 'from': 10, 'price': 65.5},
    {'variant': 'Red-30ml', 'from': 1, 'price': 90},
  ]
};

Map<String, dynamic> _product({Object? wholesale, bool hasKinds = false}) => {
      'id': 1,
      'name': 'Hand cream',
      'slug': 'hand-cream',
      'added_by': 'admin',
      'user_id': 1,
      'product_type': 'physical',
      'unit_price': 100,
      'purchase_price': 0,
      'request_status': 1,
      'discount': 10,
      'discount_type': 'percent',
      'minimum_order_qty': 1,
      'current_stock': 50,
      'variant_product': 0,
      'attributes': <int>[],
      'colors_formatted': [
        if (hasKinds) {'name': 'Red', 'code': '#ff0000'}
      ],
      'choice_options': [
        if (hasKinds)
          {
            'name': 'choice_1',
            'title': 'Size',
            'options': ['30 ml', '50 ml']
          }
      ],
      'variation': [
        if (hasKinds) ...[
          {'type': 'Red-30ml', 'price': 120, 'sku': 'a', 'qty': 9},
          {'type': 'Red-50ml', 'price': 150, 'sku': 'b', 'qty': 9},
        ]
      ],
      if (wholesale != null) 'wholesale': wholesale,
    };

ProductChoice _choice(
        {Object? wholesale,
        bool hasKinds = false,
        int quantity = 1,
        int size = 0}) =>
    ProductChoice(
        ProductDetailsModel.fromJson(
            _product(wholesale: wholesale, hasKinds: hasKinds)),
        quantity: quantity,
        options: hasKinds ? [size] : const []);

class _SignedIn extends LooseAuthService {
  @override
  bool isLoggedIn() => true;
}

/// Says what it is told to say, and keeps what it was asked.
class _Shop implements HttpClientAdapter {
  _Shop(this.answer);

  (int, Object) Function(RequestOptions asked) answer;
  final asked = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
  }

  @override
  void close({bool force = false}) {}
}

Future<DioClient> _clientOf(_Shop shop) async =>
    DioClient('https://shop.test', Dio()..httpClientAdapter = shop,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance());

void main() {
  setUpAll(readTheAppsLetters);
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));
  tearDown(() {
    DioClient.pricesDependOnWhoAsks = false;
    DioClient.clearMemoryCache();
  });

  group('a card', () {
    test('shows what one piece costs the business, in place of the discount',
        () {
      final product = Product.fromJson(_product(wholesale: _steps));

      expect((product.discount, product.discountType), (20, 'flat'));
      expect(ProductWidget.shareOff(product), 20);
    });

    test('stays as it was where the shop says no such price', () {
      for (final said in [
        null,
        {'prices': <Object>[]},
        {
          'prices': [
            {'variant': '', 'from': 10, 'price': 65.5}
          ]
        },
      ]) {
        final product = Product.fromJson(_product(wholesale: said));
        expect((product.discount, product.discountType), (10, 'percent'));
      }
    });
  });

  group('the page of a product', () {
    test('goes down a step as more are taken', () {
      expect(_choice(wholesale: _steps, quantity: 9).discount, 20);
      final ten = _choice(wholesale: _steps, quantity: 10);
      expect((ten.discount, ten.discountType), (34.5, 'flat'));
    });

    test('asks for the price of the kind that is chosen', () {
      final small = _choice(wholesale: _steps, hasKinds: true);
      expect((small.price, small.discount), (120, 30));

      final large = _choice(wholesale: _steps, hasKinds: true, size: 1);
      expect((large.price, large.discount, large.discountType),
          (150, 10, 'percent'));
      expect(large.wholesaleSteps, isEmpty);
    });

    test('is what it always was without such prices', () {
      final choice = _choice(quantity: 10);
      expect((choice.discount, choice.discountType), (10, 'percent'));
      expect(choice.wholesaleSteps, isEmpty);
    });

    testWidgets('lights the step that is reached', (tester) async {
      await ScreenHarness.open(tester,
          screen: Scaffold(
              body: WholesalePrices(
                  choice: _choice(wholesale: _steps, quantity: 12))));

      expect(find.text(words('en', 'your_wholesale_price')), findsOneWidget);
      expect(find.text('From 1 piece'), findsOneWidget);
      expect(tester.getSemantics(find.text('From 10 pieces')),
          isSemantics(isSelected: true));
      expect(tester.getSemantics(find.text('From 1 piece')),
          isSemantics(isSelected: false));
    });

    testWidgets('says nothing of it to everybody else', (tester) async {
      await ScreenHarness.open(tester,
          screen: Scaffold(body: WholesalePrices(choice: _choice())));

      expect(find.byType(Text), findsNothing);
    });
  });

  group('who signs in after another', () {
    const uri = '/api/v1/products/latest';
    (int, Object) byPass(RequestOptions asked) =>
        (200, asked.path == uri ? {'for': asked.headers['Authorization']} : 0);

    test('is not shown the prices kept for the one before', () async {
      DioClient.pricesDependOnWhoAsks = true;
      final client = await _clientOf(_Shop(byPass))
        ..updateHeader('of a pharmacy', null);
      expect((await client.get(uri)).data, {'for': 'Bearer of a pharmacy'});

      client.clearToken();
      await pumpEventQueue();
      expect((await client.get(uri)).data, {'for': 'Bearer null'});

      client.updateHeader('of somebody', null);
      await pumpEventQueue();
      expect((await client.get(uri)).data, {'for': 'Bearer of somebody'});
    });

    test('finds what was kept where every customer pays the same', () async {
      final shop = _Shop(byPass);
      final client = await _clientOf(shop);
      await client.get(uri);
      client.updateHeader('of a pharmacy', null);
      await pumpEventQueue();
      await client.get(uri);

      expect(shop.asked.where((one) => one.path == uri), hasLength(1));
    });
  });

  group('the page to ask', () {
    Future<_Shop> open(
        WidgetTester tester, (int, Object) Function(RequestOptions) answer,
        {bool isSignedIn = true}) async {
      final shop = _Shop(answer);
      final repository = WholesaleRepository(dioClient: await _clientOf(shop));
      await ScreenHarness.open(tester,
          screen: const WholesaleScreen(),
          providers: <SingleChildWidget>[
            ChangeNotifierProvider(
                create: (_) => AuthController(
                    authServiceInterface:
                        isSignedIn ? _SignedIn() : LooseAuthService())),
            Provider<WholesaleRepository>.value(value: repository),
          ]);
      await tester.runAsync(pumpEventQueue);
      await tester.pump(const Duration(milliseconds: 400));

      return shop;
    }

    testWidgets('sends the business and shows that it waits', (tester) async {
      final shop = await open(
          tester,
          (asked) => (
                200,
                asked.method == 'GET'
                    ? {'status': 'none'}
                    : {
                        'status': 'waiting',
                        'business_name': 'Corner pharmacy',
                        'business_number': '3001'
                      }
              ));

      await tester.tap(find.text(words('en', 'ask_for_wholesale_prices')).last);
      await tester.pump(const Duration(milliseconds: 400));
      expect(shop.asked.where((one) => one.method == 'POST'), isEmpty,
          reason: 'it was sent without a name');

      await tester.enterText(
          find.byType(TextFormField).at(0), 'Corner pharmacy');
      await tester.enterText(find.byType(TextFormField).at(1), '3001');
      await tester.tap(find.text(words('en', 'ask_for_wholesale_prices')).last);
      await tester.runAsync(pumpEventQueue);
      await tester.pump(const Duration(milliseconds: 400));

      expect(shop.asked.last.data, {
        'business_name': 'Corner pharmacy',
        'business_number': '3001',
        'note': ''
      });
      expect(find.text(words('en', 'your_request_is_with_us')), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Corner pharmacy'), findsOneWidget);
    });

    testWidgets('says why it was refused and lets it ask again',
        (tester) async {
      await open(
          tester,
          (_) => (
                200,
                {
                  'status': 'refused',
                  'answer': 'The number is not known.',
                  'business_name': 'Corner pharmacy'
                }
              ));

      expect(find.text('The number is not known.'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(3));
      expect(find.text('Corner pharmacy'), findsOneWidget);
    });

    testWidgets('says the smallest order to who is in', (tester) async {
      await open(
          tester, (_) => (200, {'status': 'member', 'smallest_order': 20}));

      expect(find.text(words('en', 'you_buy_at_wholesale_prices')),
          findsOneWidget);
      expect(find.textContaining('75'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    });

    testWidgets('asks a visitor to sign in and the shop for nothing',
        (tester) async {
      final shop =
          await open(tester, (_) => (200, const {}), isSignedIn: false);

      expect(shop.asked, isEmpty);
      expect(find.byType(TextFormField), findsNothing);
    });

    test('gives back the words of a refusal', () async {
      final client = await _clientOf(
          _Shop((_) => (422, {'message': 'Your request is waiting.'})));

      expect(
          await WholesaleRepository(dioClient: client)
              .ask(businessName: 'a', businessNumber: 'b', note: ''),
          (null, 'Your request is waiting.'));
    });
  });

  test('a stage the app does not know is told as not asked', () {
    expect(WholesaleStanding.fromAnswer({'status': 'other'}).mayAsk, isTrue);
  });
}
