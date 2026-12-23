import 'dart:convert';
import 'dart:io';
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
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

/// J-329: an order carries the type, the version and the storefront of the legal texts the checkout showed, whichever of the four ways it is
/// paid, so that the server can record the text the customer read even when another has been published since.
///
/// The pages are read from the file the server's own test holds its route to
/// (`AnOrderOfTheAppNamesTheLegalTextsItsCustomerWasShownTest`, `tests/Fixtures/contracts/legal-texts-kw.json`), the order goes through the
/// app's own controller, service, repository and client, and what is asserted is the request that left.
List<Map<String, dynamic>> _pagesOfTheServer() => (json.decode(
            File('test/fixtures/legal_texts_kw_pages.json').readAsStringSync())
        as List<dynamic>)
    .cast<Map<String, dynamic>>();

/// What the server names of the texts, in the order the checkout links them.
List<dynamic> _textsNamed() => <dynamic>[
      for (final Map<String, dynamic> page in _pagesOfTheServer())
        page['legal_text'],
    ];

class _Pages extends SplashWithConfig {
  _Pages(this._pages) : super(shopConfig());

  final List<BusinessPageModel> _pages;

  @override
  List<BusinessPageModel>? get defaultBusinessPages => _pages;
}

/// Records the one request that leaves, and refuses it.
class _Server implements HttpClientAdapter {
  final List<RequestOptions> asked = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);

    return ResponseBody.fromString(jsonEncode(<String, dynamic>{}), 422,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>[Headers.jsonContentType],
        });
  }

  @override
  void close({bool force = false}) {}
}

typedef _WayToPay = ({
  String address,
  Future<void> Function(CheckoutController checkout) order
});

Future<void> _place(CheckoutController checkout,
        {bool offline = false, bool wallet = false}) =>
    checkout.placeOrder(
        callback: (bool _, String __, String ___, bool ____) {},
        addressID: '12',
        isfOffline: offline,
        wallet: wallet);

final Map<String, _WayToPay> _waysToPay = <String, _WayToPay>{
  'on delivery': (address: AppConstants.orderPlaceUri, order: _place),
  'offline': (
    address: AppConstants.offlinePayment,
    order: (CheckoutController checkout) => _place(checkout, offline: true)
  ),
  'from the wallet': (
    address: AppConstants.walletPayment,
    order: (CheckoutController checkout) => _place(checkout, wallet: true)
  ),
  'through a gateway': (
    address: AppConstants.digitalPayment,
    order: (CheckoutController checkout) => checkout.digitalPaymentPlaceOrder(
        customerId: '7', addressId: '12', paymentMethod: 'a-gateway')
  ),
};

void main() {
  /// What the request of [way] says was accepted, or null when it says nothing.
  Future<Object?> whatItSends(WidgetTester tester, _WayToPay way,
      {required List<Map<String, dynamic>> pages, bool accepted = true}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final _Server server = _Server();
    final DioClient client = DioClient(
      'https://shop.test',
      Dio()..httpClientAdapter = server,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: preferences,
    );
    final CheckoutController checkout = CheckoutController(
        checkoutServiceInterface: CheckoutService(
            checkoutRepositoryInterface:
                CheckoutRepository(dioClient: client)));
    if (accepted) {
      checkout.toggleTermsCheck();
    }

    await ScreenHarness.open(tester,
        screen: const Scaffold(),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<SplashController>.value(
              value: _Pages(pages.map(BusinessPageModel.fromJson).toList())),
          ChangeNotifierProvider<AuthController>.value(
              value: AuthController(
                  authServiceInterface: AuthService(
                      authRepoInterface: AuthRepository(
                          dioClient: client, sharedPreferences: preferences)))),
        ]);
    await tester.runAsync(() => way.order(checkout));
    await tester.pump(const Duration(seconds: 5));

    final RequestOptions sent = server.asked.singleWhere(
        (RequestOptions asked) => asked.path.contains(way.address));

    return <String, dynamic>{
      ...sent.uri.queryParameters,
      if (sent.data is Map) ...(sent.data as Map<dynamic, dynamic>).cast(),
    }['accepted_documents'];
  }

  for (final MapEntry<String, _WayToPay> way in _waysToPay.entries) {
    group('an order paid ${way.key}', () {
      testWidgets('sends each text it showed as the page named it',
          (WidgetTester tester) async {
        final Object? sent =
            await whatItSends(tester, way.value, pages: _pagesOfTheServer());

        expect(json.decode(sent! as String), _textsNamed());
      });

      testWidgets('sends the names alone when the pages name no version',
          (WidgetTester tester) async {
        final Object? sent =
            await whatItSends(tester, way.value, pages: <Map<String, dynamic>>[
          for (final Map<String, dynamic> page in _pagesOfTheServer())
            <String, dynamic>{'slug': page['slug']},
        ]);

        expect(sent, 'terms-and-conditions,privacy-policy,refund-policy');
      });

      testWidgets('says nothing while the box is not ticked',
          (WidgetTester tester) async {
        expect(
            await whatItSends(tester, way.value,
                pages: _pagesOfTheServer(), accepted: false),
            isNull);
      });
    });
  }

  test('a page keeps what it said of its text when it is stored', () {
    final Map<String, dynamic> page = _pagesOfTheServer().first;

    expect(
        jsonDecode(jsonEncode(BusinessPageModel.fromJson(page)))['legal_text'],
        page['legal_text']);
  });

  test(
      'a page that names no version, or no storefront, is a page that says nothing',
      () {
    for (final Object? said in <Object?>[
      null,
      'terms',
      <String, dynamic>{'type': 'terms', 'storefront': 'KW'},
      <String, dynamic>{'type': 'terms', 'version': '1', 'storefront': ' '},
    ]) {
      expect(
          BusinessPageModel.fromJson(
              <String, dynamic>{'slug': 'x', 'legal_text': said}).legalText,
          isNull);
    }
  });
}
