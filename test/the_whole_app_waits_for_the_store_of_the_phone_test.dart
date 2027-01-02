import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/features/dashboard/screens/dashboard_screen.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';
import 'package:syriapharmacy/main.dart' show database;

import 'app_screen_harness.dart';
import 'the_whole_app.dart';

/// What the tests over the whole app rest on: a list is read from the phone first, and a phone that is slow at it is waited for.
void main() {
  testWidgets('a store that takes its time holds back the end of the waiting',
      (tester) async {
    final TheWholeApp app = await TheWholeApp.of(tester);
    await ScreenHarness.open(tester,
        screen: const DashBoardScreen(pageIndex: 0), providers: app.providers);
    await TheWholeApp.letItRun(tester);
    DioClient.clearMemoryCache();
    final ProductController products = app.held<ProductController>();

    bool isBusy = true;
    final Stopwatch busy = Stopwatch()..start();
    database
        .customSelect('WITH RECURSIVE n(x) AS '
            '(SELECT 1 UNION ALL SELECT x + 1 FROM n LIMIT 6000000) '
            'SELECT max(x) FROM n')
        .get()
        .whenComplete(() {
      isBusy = false;
      busy.stop();
    });
    products.getAllProductModelByType(
        offset: 1, type: ProductType.latestProduct);
    expect(products.allProductModel, isNull);
    await TheWholeApp.letItRun(tester);

    expect(isBusy, isFalse);
    expect(busy.elapsedMilliseconds, greaterThan(400),
        reason: 'longer than the turns of the waiting');
    expect(products.allProductModel, isNotNull);
    await tester.pump(const Duration(seconds: 11));
  });
}
