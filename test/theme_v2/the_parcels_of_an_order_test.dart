import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/parcels/notice_of_parcels.dart';
import 'package:syriapharmacy/features/parcels/order_parcels.dart';
import 'package:syriapharmacy/features/parcels/parcels_repository.dart';

import '../app_screen_harness.dart';
import 'worn.dart';

/// Answers as `FulfillmentController` of the shop does.
class _Shop implements HttpClientAdapter {
  _Shop(this.answers);

  final Map<String, Object?> answers;
  final List<Uri> asked = <Uri>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options.uri);
    final answer = answers[options.uri.path];

    return ResponseBody.fromString(
        jsonEncode(answer ?? {}), answer == null ? 404 : 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }

  @override
  void close({bool force = false}) {}
}

const _ofAnOrder = '/api/v1/customer/order/fulfillments';
const _ofTheBasket = '/api/v1/cart/fulfillment-notice';

final _twoParcels = {
  'fulfillments': {
    'notice': 'Your order comes in several parcels.',
    'status': 'partially_delivered',
    'status_label': 'Partly delivered',
    'shipments': [
      {
        'shipment_number': 1,
        'status': 'delivered',
        'status_label': 'Delivered',
        'sent_by': 'Bosta',
        'tracking_number': 'TR-771',
        'tracking_url': 'https://courier.test/TR-771',
        'items': [
          {'name': 'Rose water', 'quantity': 2}
        ],
      },
      {
        'shipment_number': 2,
        'status': 'on_the_way',
        'status_label': 'On the way',
        'tracking_number': null,
        'tracking_url': 'javascript:alert(1)',
        'items': [
          {'name': 'Night cream', 'quantity': 1}
        ],
      },
    ],
  }
};

void main() {
  late SharedPreferences settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    settings = await SharedPreferences.getInstance();
  });

  Future<_Shop> show(
      WidgetTester tester, Map<String, Object?> answers, Widget part) async {
    final shop = _Shop(answers);
    final client = DioClient('https://shop.test', Dio(),
        loggingInterceptor: LoggingInterceptor(), sharedPreferences: settings);
    client.dio!.httpClientAdapter = shop;
    await tester.pumpWidget(Provider<ParcelsRepository>.value(
      value: ParcelsRepository(dioClient: client, guestId: () => '77'),
      child: wearing(lookOf(), SingleChildScrollView(child: part)),
    ));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    return shop;
  }

  testWidgets('each parcel says how far it is and what lies in it',
      (tester) async {
    final shop = await show(
        tester, {_ofAnOrder: _twoParcels}, OrderParcels(Orders(id: 100012)));

    expect(shop.asked.single.queryParameters,
        {'order_id': '100012', 'guest_id': '77'});
    expect(find.text('Bosta'), findsOneWidget);
    expect(find.text('Delivery company'), findsOneWidget,
        reason: 'the second parcel names nobody');
    expect(find.byType(LavkooStatus), findsNWidgets(2));
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.text('On the way'), findsOneWidget);
    expect(find.textContaining('Rose water'), findsOneWidget);
    expect(find.textContaining('Night cream'), findsOneWidget);
    expect(find.text('TR-771'), findsOneWidget);
    expect(find.text(words('en', 'follow_the_parcel')), findsOneWidget,
        reason: 'only an address of the web leads anywhere');
    expect(find.text('Your order comes in several parcels.'), findsOneWidget);
  });

  testWidgets('an order the shop sends itself is shown as before',
      (tester) async {
    await show(
        tester,
        {
          _ofAnOrder: {'fulfillments': null}
        },
        OrderParcels(Orders(id: 1)));
    expect(find.byType(LavkooPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a shop that does not know the address is shown as before',
      (tester) async {
    await show(
        tester,
        const {},
        Column(
            children: [OrderParcels(Orders(id: 1)), const NoticeOfParcels()]));
    expect(find.byType(Text), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a basket of several parcels is told of before it is ordered',
      (tester) async {
    await show(
        tester,
        {
          _ofTheBasket: {
            'mixed_provider_notice': {
              'show': true,
              'message': 'Your order comes in several parcels.',
              'sources': 2
            }
          }
        },
        const NoticeOfParcels());
    expect(find.text('Your order comes in several parcels.'), findsOneWidget);
  });
}
