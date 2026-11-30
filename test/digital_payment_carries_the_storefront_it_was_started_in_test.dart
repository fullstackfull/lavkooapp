import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// An adapter that records every request that left the client and, when asked, holds its answer
/// back until the test releases it — so the test can do something (switch storefront) while a
/// request is genuinely in flight rather than before or after it.
class _HoldingAdapter implements HttpClientAdapter {
  final List<RequestOptions> sent = <RequestOptions>[];

  /// While this is non-null the next answer waits for it.
  Completer<void>? hold;

  /// Completes the first time a request is recorded, so a test can wait for the request to have
  /// left without waiting for its answer.
  final Completer<void> hasLeft = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add(options);
    if (!hasLeft.isCompleted) {
      hasLeft.complete();
    }

    final Completer<void>? waiting = hold;
    if (waiting != null) {
      hold = null;
      await waiting.future;
    }

    return ResponseBody.fromString(
      jsonEncode(<String, dynamic>{'redirect_link': 'https://pay.test'}),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// J-09 criterion: a payment started in one storefront finishes there even if the customer
/// switched meanwhile.
///
/// The server holds the half that decides: `PaymentStorefront` records the storefront the
/// `digital-payment` request was served from and binds the callback back to it, so a storefront
/// switched off, removed or merely left behind since the payment started is still the one the
/// payment is finished in (tests/Feature/Storefront/PaymentStorefrontTest). That half only works
/// if the app's half is true, and the app's half is one thing: the request that STARTS the payment
/// must carry the storefront the customer was on when they pressed pay, and must keep carrying it
/// however the choice moves afterwards. If the stamp were taken late — read again at some point
/// after the request was built — a customer who switched market while the gateway sheet was
/// opening would have their payment recorded against, and so finished in, the market they left
/// for, and that is the one thing the server's half cannot repair.
///
/// Driven through the real `DioClient` with an adapter that records what left the client and holds
/// its answer, so the switch happens while the request is genuinely in flight.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _HoldingAdapter adapter;
  late SharedPreferences preferences;
  late DioClient dioClient;

  Future<void> buildTheClientOn(String storefrontCode) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.userLoginToken: 'a-token',
      AppConstants.analyticsClientId: 'test-client-id',
      AppConstants.languageCode: 'en',
      AppConstants.storefrontCountry: storefrontCode,
    });
    preferences = await SharedPreferences.getInstance();
    adapter = _HoldingAdapter();
    dioClient = DioClient(
      'https://shop.test',
      Dio()..httpClientAdapter = adapter,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: preferences,
    );
  }

  /// What the app does when the customer changes market: the choice is stored, and the client is
  /// told to rebuild its headers from it.
  Future<void> switchTo(String storefrontCode) async {
    await preferences.setString(
        AppConstants.storefrontCountry, storefrontCode);
    dioClient.updateHeader(null, null);
  }

  Future<Response> startThePayment() => dioClient.post(
        AppConstants.digitalPayment,
        data: <String, dynamic>{'payment_method': 'card'},
      );

  String? storefrontOf(RequestOptions options) =>
      options.headers[AppConstants.storefrontHeader]?.toString();

  setUp(() async {
    await buildTheClientOn('AE');
  });

  group('the request that starts the payment', () {
    test('goes to the digital-payment address, once, by POST', () async {
      await startThePayment();

      expect(adapter.sent.length, 1,
          reason: 'one press of pay, one payment started');
      expect(adapter.sent.single.uri.path, endsWith('digital-payment'));
      expect(adapter.sent.single.method, 'POST');
    });
  });

  group('with storefronts on', () {
    test('carries the storefront the payment was started in', () async {
      await startThePayment();

      expect(storefrontOf(adapter.sent.single), 'AE');
    }, skip: _onlyWithTheFlag);

    test(
        'is not re-stamped by a switch made while it is still in flight: the payment keeps the market it was started in',
        () async {
      final Completer<void> release = Completer<void>();
      adapter.hold = release;

      final Future<Response> payment = startThePayment();
      await adapter.hasLeft.future;

      await switchTo('SA');

      expect(storefrontOf(adapter.sent.single), 'AE',
          reason:
              'the stamp is taken when the request is built, so the market the customer left for cannot claim the payment');

      release.complete();
      await payment;

      expect(storefrontOf(adapter.sent.single), 'AE',
          reason:
              'and it is still the started-in market once the answer lands');
    }, skip: _onlyWithTheFlag);

    test('the switch did take effect: the next payment carries the new market',
        () async {
      await startThePayment();
      await switchTo('SA');
      await startThePayment();

      expect(adapter.sent.length, 2);
      expect(storefrontOf(adapter.sent.first), 'AE');
      expect(storefrontOf(adapter.sent.last), 'SA',
          reason:
              'a payment started after the switch belongs to the market it was started in, which is the new one');
    }, skip: _onlyWithTheFlag);

    test(
        'a payment started on a market this build does not know falls back rather than naming it',
        () async {
      await buildTheClientOn('ZZ');

      await startThePayment();

      expect(storefrontOf(adapter.sent.single), isNotNull);
      expect(storefrontOf(adapter.sent.single), isNot('ZZ'),
          reason:
              'the server would record a code it cannot resolve and bind the callback to nothing');
    }, skip: _onlyWithTheFlag);
  });

  group('with storefronts off', () {
    test('the payment carries no storefront header at all', () async {
      await startThePayment();

      expect(adapter.sent.single.headers,
          isNot(contains(AppConstants.storefrontHeader)),
          reason:
              'the build that ships today starts a payment exactly as it always did');
    }, skip: _onlyWithoutTheFlag);
  });
}

/// These cases assert the build made with `--dart-define=GCC_STOREFRONTS_ENABLED=true`; CI runs the
/// suite in both settings of the flag, so each group is asserted in the build it describes.
final String? _onlyWithTheFlag = StorefrontConfig.enabled
    ? null
    : 'asserts the build made with GCC_STOREFRONTS_ENABLED=true';

final String? _onlyWithoutTheFlag = StorefrontConfig.enabled
    ? 'asserts the build made without GCC_STOREFRONTS_ENABLED'
    : null;
