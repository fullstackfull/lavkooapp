import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/domain/models/review_body.dart';
import 'package:syriapharmacy/features/review/domain/services/review_service_interface.dart';
import 'package:syriapharmacy/features/review/widgets/review_dialog_widget.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;

import '../app_screen_harness.dart';

/// A shop that knows one review, of the product 7, and answers a new one as it is told to.
class _Shop implements ReviewServiceInterface {
  int? sendsBack = 200;
  Completer<void>? isAsked;
  final List<String?> sent = [];

  @override
  Future<ApiResponseModel> getOrderWiseReview(
      String productID, String orderId) async {
    await isAsked?.future;
    if (productID != '7') return ApiResponseModel.withError('');
    return answered({
      'id': 3,
      'product_id': 7,
      'rating': 4,
      'comment': 'Soft and light',
      'attachment_full_url': <Object>[],
    });
  }

  @override
  Future<http.StreamedResponse> submitReview(
      ReviewBody reviewBody, List<File> files, bool update) async {
    sent.add(reviewBody.comment);
    if (sendsBack == null) throw const SocketException('no network');
    return http.StreamedResponse(const Stream.empty(), sendsBack!,
        reasonPhrase: 'Forbidden');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Orders extends ChangeNotifier implements OrderDetailsController {
  @override
  List<OrderDetailsModel>? get orderDetails => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late _Shop shop;
  late ReviewController reviews;

  setUp(() {
    shop = _Shop();
    reviews = ReviewController(reviewServiceInterface: shop);
  });

  Future<void> open(WidgetTester tester, String product,
          {String language = 'en'}) =>
      ScreenHarness.open(tester,
          locale: Locale(language),
          providers: [
            ChangeNotifierProvider<ReviewController>.value(value: reviews),
            ChangeNotifierProvider<OrderDetailsController>(
                create: (_) => _Orders()),
          ],
          screen: Scaffold(
            body: ReviewDialog(
                productID: product,
                orderId: '42',
                orderType: 'default_type',
                callback: null,
                orderDetailsModel:
                    OrderDetailsModel(qty: 1, price: 20, discount: 0)),
          ));

  testWidgets('what was written about one product is not shown for another',
      (tester) async {
    await open(tester, '7');
    expect(find.text('Soft and light'), findsOneWidget);
    expect(reviews.rating, 4);

    reviews.removeData();
    await tester.pumpWidget(const SizedBox());
    await open(tester, '8');
    expect(find.text('Soft and light'), findsNothing);
    expect(reviews.orderWiseReview, isNull);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('a sheet put away before the shop answered breaks nothing',
      (tester) async {
    shop.isAsked = Completer();
    await open(tester, '7');
    navigatorKey.currentState!.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    shop.isAsked!.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(reviews.rating, 0);
  });

  for (final (language, answer) in const [('ar', 500), ('en', null)]) {
    testWidgets(
        'one that could not be sent stays and says so in words, $language',
        (tester) async {
      shop.sendsBack = answer;
      await open(tester, '7', language: language);
      await tester.enterText(find.byType(TextField), 'Soft, and it lasts');
      await tester.tap(find.text(words(language, 'submit')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(shop.sent, ['Soft, and it lasts']);
      expect(find.text(words(language, 'could_not_be_sent')), findsWidgets);
      expect(find.textContaining('Forbidden'), findsNothing);
      expect(find.text('Soft, and it lasts'), findsOneWidget);
      expect(reviews.isLoading, isFalse, reason: 'it can be sent again');
    });
  }
}
