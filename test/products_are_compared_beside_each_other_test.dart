import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/compare/screens/compare_product_screen.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';

import 'app_screen_harness.dart';

/// Two products stand beside each other in the comparison, and what can be done with each stands on one line however long their names are.
void main() {
  testWidgets('a product in the comparison is drawn', (tester) async {
    await ScreenHarness.open(tester,
        screen: Scaffold(
            body: SingleChildScrollView(
                child: IntrinsicHeight(
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
              for (final name in const [
                'Cream',
                'A serum for the face whose name does not end on the first line'
              ])
                Expanded(
                    child: CompareCard(product: Product(id: 1, name: name)))
            ])))));

    expect(tester.takeException(), isNull);
    final removals = find.byIcon(Icons.close_rounded);
    expect(removals, findsNWidgets(2));
    expect(tester.getCenter(removals.first).dy,
        closeTo(tester.getCenter(removals.last).dy, 1));
  });
}
