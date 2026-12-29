import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/compare/domain/services/compare_service_interface.dart';

import 'app_screen_harness.dart';

/// The comparison as the shop keeps it: naming a product puts it in, and naming it again takes it out.
class _Shop extends Fake implements CompareServiceInterface {
  final List<int> kept = [3, 5, 8];
  bool isOpen = true;

  Future<dynamic> _answer(void Function() done, [Object? told]) async {
    if (!isOpen) return ApiResponseModel.withError('The shop is shut');
    done();
    return answered(told ?? {'message': 'ok'});
  }

  @override
  Future<dynamic> addCompareProductList(int id) =>
      _answer(() => kept.contains(id) ? kept.remove(id) : kept.add(id));

  @override
  Future<dynamic> removeAllCompareProductList() => _answer(kept.clear);

  @override
  Future<dynamic> getList() async => answered({
        'compare_lists': [
          for (final id in kept)
            {
              'id': id,
              'product_id': id,
              'product': {'id': id, 'name': 'Cream $id'}
            }
        ]
      });
}

void main() {
  late _Shop shop;
  late CompareController comparison;

  Future<void> open(WidgetTester tester) async {
    shop = _Shop();
    comparison = CompareController(compareServiceInterface: shop)
      ..getCompareList();
    await ScreenHarness.open(tester, screen: const Scaffold());
    await tester.pumpAndSettle();
  }

  testWidgets('a product that was taken away is put back', (tester) async {
    await open(tester);
    await comparison.takeAway(comparison.compareModel!.compareLists![1]);
    expect(shop.kept, [3, 8]);
    expect(comparison.takenAway.map((one) => one.productId), [5]);

    await comparison.putBack();
    expect(shop.kept, [3, 8, 5]);
    expect(comparison.takenAway, isEmpty);
  });

  testWidgets('all of them come back in the order they had', (tester) async {
    await open(tester);
    await comparison.removeAllCompareList();
    expect(shop.kept, isEmpty);

    await comparison.putBack();
    expect(shop.kept, [3, 5, 8]);
  });

  testWidgets('what the shop does not take back is still offered',
      (tester) async {
    await open(tester);
    await comparison.removeAllCompareList();
    shop.isOpen = false;
    await comparison.putBack();
    await tester.pump(const Duration(seconds: 5));
    expect(shop.kept, isEmpty);
    expect(comparison.takenAway, hasLength(3));
  });
}
