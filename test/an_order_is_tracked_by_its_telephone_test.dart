import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/tracking/screens/tracking_result_screen.dart';

import 'a_shop_of_fakes.dart';
import 'app_screen_harness.dart';

/// The shop tells the hours of an order to its own customer alone: anybody else is answered nothing.
class _Shop extends Fake implements OrderDetailsServiceInterface {
  @override
  Future<dynamic> getTrackOrderDetailsId(String orderId) async =>
      ApiResponseModel.withError('not found');

  @override
  Future<dynamic> trackOrder(String orderId, String phoneNumber) async =>
      ApiResponseModel.withSuccess(Response<dynamic>(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: [
            {
              'order_id': 7,
              'price': 10,
              'tax': 0,
              'discount': 0,
              'order': {'is_shipping_free': 0, 'order_status': 'processing'},
            }
          ]));
}

void main() {
  Future<OrderDetailsController> open(WidgetTester tester, String order) async {
    final tracking = OrderDetailsController(orderDetailsServiceInterface: _Shop());
    await tracking.trackOrder(orderId: '7', phoneNumber: '+966500000000');
    await ScreenHarness.open(tester,
        screen: TrackingResultScreen(orderID: order),
        providers: [
          ChangeNotifierProvider.value(value: tracking),
          ChangeNotifierProvider(
              create: (_) =>
                  AuthController(authServiceInterface: LooseAuthService())),
        ]);
    await tester.pumpAndSettle();

    return tracking;
  }

  testWidgets('an order opened by its telephone shows how far it has come',
      (tester) async {
    final tracking = await open(tester, '7');
    final history = tracking.trackOrderDetailsModel!.history!;

    expect(history.preparingForShipment!.status, isTrue);
    expect(history.orderIsOnTheWay!.status, isFalse);
    expect(find.text(words('en', 'preparing_for_shipment')), findsOneWidget);
  });
}
