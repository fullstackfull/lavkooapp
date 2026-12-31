import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/di_container.dart' as di;

/// Keeps what the app would have told the shop; nothing leaves the test.
class _Listener implements HttpClientAdapter {
  final List<String> told = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final events = (options.data as Map<String, dynamic>)['events'] as List;
    told.addAll(events.map((event) => jsonEncode(event)));
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each step is told once for a checkout, and never without one',
      () async {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
    final listener = _Listener();
    final dio = Dio()..httpClientAdapter = listener;
    di.sl.registerSingleton<DioClient>(DioClient('https://shop.test', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance()));
    addTearDown(di.sl.reset);
    Future<List<String>> toldBy(void Function() what) async {
      listener.told.clear();
      what();
      await pumpEventQueue();
      return List.of(listener.told);
    }

    expect(await toldBy(AnalyticsReporter.checkoutPaymentChosen), isEmpty,
        reason: 'a wallet is filled with the same ways to pay');
    expect(await toldBy(AnalyticsReporter.checkoutOpened),
        <String>['{"name":"checkout_started"}']);
    expect(await toldBy(AnalyticsReporter.checkoutPaymentChosen), <String>[
      '{"name":"checkout_address_set"}',
      '{"name":"checkout_shipping_set"}',
      '{"name":"checkout_payment_selected"}',
    ]);
    expect(await toldBy(AnalyticsReporter.checkoutPaymentChosen), isEmpty);
    expect(await toldBy(AnalyticsReporter.checkoutAddressChosen), isEmpty);
    AnalyticsReporter.checkoutClosed();
    expect(await toldBy(AnalyticsReporter.checkoutPaymentChosen), isEmpty);
  });
}
