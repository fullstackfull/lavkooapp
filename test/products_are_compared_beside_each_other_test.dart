import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/compare/widgets/compared_product.dart';
import 'package:syriapharmacy/features/compare/widgets/lately_seen.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';

import 'app_screen_harness.dart';

class _Shop extends Fake implements SearchProductServiceInterface {
  @override
  Future<dynamic> getProductsByIds(List<int> ids) async => answered({
        'products': [
          for (final id in ids)
            {'id': id, 'name': 'Cream $id', 'unit_price': 20}
        ]
      });
}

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

  testWidgets('what was looked at last is taken with one touch',
      (tester) async {
    final isAsked = ValueNotifier(false);
    final taken = <int>[];
    await ScreenHarness.open(
      tester,
      providers: [
        ChangeNotifierProvider(
            create: (_) => SearchProductController(
                searchProductServiceInterface: _Shop())),
      ],
      screen: Scaffold(
        body: ValueListenableBuilder(
          valueListenable: isAsked,
          builder: (context, asked, _) => asked
              ? LatelySeen(
                  without: const [5],
                  onTake: (product) => taken.add(product.id))
              : const SizedBox(),
        ),
      ),
    );
    for (final id in [3, 5, 8]) {
      await RecentlyViewed.add(id);
    }
    isAsked.value = true;
    await tester.pumpAndSettle();

    expect(find.text('Cream 5'), findsNothing,
        reason: 'it stands in the comparison already');
    expect(tester.getCenter(find.text('Cream 8')).dx,
        lessThan(tester.getCenter(find.text('Cream 3')).dx),
        reason: 'the last one comes first');

    await tester.tap(find.text('Cream 3'));
    await tester.pumpAndSettle();
    expect(taken, [3]);
  });
}
