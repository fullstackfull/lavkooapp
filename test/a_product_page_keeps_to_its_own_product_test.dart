import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';

import 'app_screen_harness.dart';

class _AnswersLater extends Fake implements ProductDetailsServiceInterface {
  final Map<String, Completer<dynamic>> asked = {};

  @override
  Future<dynamic> get(String productID) =>
      (asked[productID] = Completer<dynamic>()).future;
}

/// Every product's page reads the one controller. A page opened from another takes what it holds, and a slow answer may come after its
/// page was left.
void main() {
  testWidgets(
      'an answer about a product that was left is not shown for the next one',
      (tester) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    final server = _AnswersLater();
    final controller =
        ProductDetailsController(productDetailsServiceInterface: server);

    unawaited(controller.getProductDetails(context, 'cream', 'cream'));
    expect(controller.isAbout('cream'), isTrue);

    unawaited(controller.getProductDetails(context, 'serum', 'serum'));
    expect(controller.isAbout('cream'), isFalse,
        reason: 'the page of the cream asks again when it is seen again');
    expect(controller.isAbout('serum'), isTrue);

    server.asked['cream']!.complete(answered(<String, dynamic>{}));
    await tester.pump();
    expect(controller.isDetails, isTrue, reason: 'the serum is still awaited');

    server.asked['serum']!.complete(answered(<String, dynamic>{}));
    await tester.pump();
    expect(controller.isDetails, isFalse);
  });

  testWidgets(
      'a product that is asked for again stays until it has come, and where no answer comes',
      (tester) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    final server = _AnswersLater();
    final controller =
        ProductDetailsController(productDetailsServiceInterface: server);

    unawaited(
        controller.getProductDetails(context, 'cream', 'cream', isAnew: true));
    expect(controller.isDetails, isFalse, reason: 'nothing takes its place');

    server.asked['cream']!.complete(ApiResponseModel.withError('no answer'));
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'nobody is told of it');
    expect(controller.isDetails, isFalse);
  });
}
