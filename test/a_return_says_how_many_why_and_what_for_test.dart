import 'dart:convert';

import 'package:dio/dio.dart' show Response, RequestOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/domain/services/refund_service_interface.dart';
import 'package:syriapharmacy/features/refund/screens/guest_order_screen.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_request_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_details_widget.dart';

import 'app_screen_harness.dart';

const Map<String, dynamic> _form = {
  'by_the_piece': true,
  'pieces_left': 3,
  'worth': [10.0, 20.0, 30.005],
  'reasons': [
    {'code': 'damaged', 'label': 'It is damaged'},
    {'code': 'wrong_item', 'label': 'It is another product'},
  ],
  'exchange': [
    {'variant': 'Red', 'label': 'Red', 'left': 4},
    {'variant': 'Rose', 'label': 'Rose', 'left': 2},
  ],
};

class _Shop implements RefundServiceInterface {
  int left = 3;
  Map<String, String>? sent;
  bool? wasAGuest;
  final asked = <String>[];

  @override
  Future<dynamic> getRefundInfo(int? orderDetailsId) async => answered({
        'already_requested': left < 1,
        'expired': false,
        'refund': {
          'product_price': 10,
          'quntity': 3,
          'product_total_discount': 0,
          'product_total_tax': 0,
          'subtotal': 30,
          'coupon_discount': 0,
          'refund_amount': 30.005,
          'referral_discount': 0,
        },
        ..._form,
        'pieces_left': left,
      });

  @override
  Future<dynamic> refundRequest(int? orderDetailsId, double? amount,
      String refundReason, List<dynamic> file,
      {Map<String, String> more = const {}, bool isAGuest = false}) async {
    sent = {...more, 'amount': '$amount'};
    wasAGuest = isAGuest;
    left -= int.parse(more['quantity'] ?? '3');
    return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode('taken'))), 200);
  }

  @override
  Future<dynamic> getRefundResult(int? orderDetailsId) async => answered({
        for (final amount in [
          'product_price',
          'product_total_discount',
          'product_total_tax',
          'subtotal',
          'coupon_discount',
          'refund_amount',
        ])
          amount: 0,
        'quntity': 3,
        'refund_request': [
          {'id': 1, 'status': 'approved', 'amount': 10, 'refund_reason': 'A'},
          {'id': 2, 'status': 'rejected', 'amount': 10, 'refund_reason': 'B'},
        ],
        'requests': [
          {
            'id': 1,
            'quantity': 1,
            'wanted': 'exchange',
            'wanted_variant': 'Rose',
            'exchange_order_id': 100009,
            'instructions': 'Bring it to the shop',
            'return_shipment': {
              'reference': 'RET-1',
              'status': 'in_transit',
              'step': 'Your parcel is on its way',
              'carrier': 'A carrier',
              'tracking_number': 'TR 1',
            },
          },
          {
            'id': 2,
            'quantity': 1,
            'second_look': {'may_be_asked': true, 'against': 'refusal'},
          },
        ],
        'may_ask_for_more': true,
      });

  @override
  Future<dynamic> guestOrder(String what, Map<String, dynamic> asked) async {
    this.asked.add(what);
    return switch (what) {
      'code' => answered({
          'sent_to': ['••••321']
        }),
      'open' => asked['code'] == '123456'
          ? answered({'key': 'k'})
          : ApiResponseModel<Response<dynamic>>.withSuccess(Response(
              requestOptions: RequestOptions(path: '/'), statusCode: 403)),
      _ => answered({
          'may_be_called_off': true,
          'lines': [
            {
              'id': 7,
              'may_go_back': true,
              ..._form,
              'pieces_left': left,
              'requests': []
            }
          ]
        }),
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Orders implements OrderDetailsServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

OrderDetailsModel _line() => OrderDetailsModel.fromJson({
      'id': 7,
      'order_id': 8,
      'qty': 3,
      'price': 10,
      'tax': 0,
      'discount': 0,
      'refund_request': 0,
      'order': {'id': 8, 'order_status': 'delivered', 'is_shipping_free': 0},
    });

void main() {
  late _Shop shop;
  late RefundController refunds;

  Future<ScreenHarness> open(WidgetTester tester, Widget screen) =>
      ScreenHarness.open(tester,
          screen: screen,
          config: shopConfig(),
          providers: [
            ChangeNotifierProvider.value(value: refunds),
            ChangeNotifierProvider(
                create: (_) => OrderDetailsController(
                    orderDetailsServiceInterface: _Orders())),
          ]);

  setUp(() {
    shop = _Shop();
    refunds = RefundController(refundServiceInterface: shop);
  });

  testWidgets(
      'two of three go back for another shade, with a reason of the list',
      (tester) async {
    await refunds.getRefundReqInfo(7);
    final page = await open(tester, RefundRequestWidget(line: _line()));

    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pump(const Duration(seconds: 1));
    await tester
        .tap(find.widgetWithText(LavkooChoice, page.word('another_one_of_it')));
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Rose'));
    await tester.tap(find.text('Rose'));
    await tester.tap(find.text(page.word('send_request')));
    await tester.pump(const Duration(seconds: 1));
    expect(shop.sent, isNull, reason: 'no reason was chosen yet');

    await tester.ensureVisible(find.text('It is damaged'));
    await tester.tap(find.text('It is damaged'));
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text(page.word('send_request')));
    await tester.pump(const Duration(seconds: 1));

    expect(shop.sent, {
      'quantity': '2',
      'reason_code': 'damaged',
      'wanted': 'exchange',
      'wanted_variant': 'Rose',
      'amount': '20.0',
    });
    expect(shop.wasAGuest, isFalse);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('where the parcel is and a second look stand with the request',
      (tester) async {
    final page = await open(tester, RefundDetailsWidget(line: _line()));
    await tester.pump(const Duration(seconds: 1));

    final list = find.byType(Scrollable).first;
    for (final said in [
      page.word('ask_the_platform_to_look'),
      'Bring it to the shop',
      'Your parcel is on its way',
      'TR 1',
      page.word('give_back_more_of_it'),
    ]) {
      await tester.scrollUntilVisible(find.text(said), 200, scrollable: list);
      expect(find.text(said), findsOneWidget);
    }
  });

  testWidgets('a guest opens the order with a code and sends pieces of it back',
      (tester) async {
    final page = await open(
        tester, GuestOrderScreen(orderId: '8', phone: '+1', lines: [_line()]));

    await tester.tap(find.text(page.word('send_me_the_code')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('••••321'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.pump(const Duration(seconds: 1));
    expect(shop.asked, ['code', 'open', 'show']);
    expect(find.text(page.word('cancel_order')), findsOneWidget);

    await tester.tap(find.text(page.word('req_refund')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('It is damaged'));
    await tester.tap(find.text('It is damaged'));
    await tester.ensureVisible(find.byType(CustomTextFieldWidget));
    await tester.enterText(find.byType(CustomTextFieldWidget), 'It leaks');
    await tester.tap(find.text(page.word('send_request')));
    await tester.pump(const Duration(seconds: 1));

    expect(shop.wasAGuest, isTrue);
    expect(shop.sent, containsPair('key', 'k'));
    expect(shop.sent, containsPair('quantity', '2'));
    await tester.pump(const Duration(seconds: 5));
  });
}
