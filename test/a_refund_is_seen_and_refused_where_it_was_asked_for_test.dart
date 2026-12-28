import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/refund_product_widget.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/domain/services/refund_service_interface.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_request_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_details_widget.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/domain/services/review_service_interface.dart';

import 'app_screen_harness.dart';

const _refusal = 'You have too few points for that';

/// Takes no request, and holds one that was made before.
class _Shop implements RefundServiceInterface {
  @override
  Future<dynamic> getRefundInfo(int? orderDetailsId) async =>
      ApiResponseModel<Response<dynamic>>.withSuccess(Response<dynamic>(
          requestOptions: RequestOptions(path: '/'),
          statusCode: 202,
          data: {'message': _refusal}));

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
        'quntity': 1,
        'refund_request': [
          {'id': 1, 'status': 'refunded', 'amount': 10, 'refund_reason': ''}
        ]
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Reviews implements ReviewServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

OrderDetailsModel _line({required int refundRequest}) =>
    OrderDetailsModel.fromJson({
      'id': 7,
      'order_id': 8,
      'qty': 1,
      'price': 10,
      'tax': 0,
      'discount': 0,
      'refund_request': refundRequest,
      'refund_started_at': DateTime.now().toIso8601String(),
      'order': {'id': 8, 'order_status': 'delivered', 'is_shipping_free': 0},
    });

void main() {
  Future<ScreenHarness> open(WidgetTester tester,
          {required int refundRequest}) =>
      ScreenHarness.open(
        tester,
        screen: Scaffold(
            body: RefundProductWidget(_line(refundRequest: refundRequest),
                orderType: 'default_type')),
        config: shopConfig()..refundDayLimit = 10,
        providers: [
          ChangeNotifierProvider(
              create: (_) => RefundController(refundServiceInterface: _Shop())),
          ChangeNotifierProvider(
              create: (_) =>
                  ReviewController(reviewServiceInterface: _Reviews())),
        ],
      );

  testWidgets('why a request is not taken stands under what was asked for',
      (tester) async {
    final page = await open(tester, refundRequest: 0);

    await tester.tap(find.text(page.word('req_refund')));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text(_refusal), findsOneWidget);
    expect(find.byType(RefundRequestWidget), findsNothing);
  });

  testWidgets('a request that was made is seen however few points are left',
      (tester) async {
    final page = await open(tester, refundRequest: 1);

    await tester.tap(find.text(page.word('view_refund')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(RefundDetailsWidget), findsOneWidget);
    expect(find.text(page.word('refunded')), findsOneWidget);
    expect(find.text(_refusal), findsNothing);
  });
}
