import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:syriapharmacy/features/search_product/widgets/partial_matched_widget.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;

import 'app_screen_harness.dart';

class _Shop extends Fake implements SearchProductServiceInterface {
  @override
  Future<ApiResponseModel> getSearchProductName(String name) async =>
      ApiResponseModel.withError('none');
}

/// A search opened over another one: what is sorted and narrowed is what stands in the field that is seen.
void main() {
  testWidgets('the field that is seen is the one that is read', (tester) async {
    final search =
        SearchProductController(searchProductServiceInterface: _Shop());
    await ScreenHarness.open(tester,
        screen: const Scaffold(body: SearchSuggestion()),
        providers: [ChangeNotifierProvider.value(value: search)]);
    await tester.enterText(find.byType(TextField), 'toner');

    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: SearchSuggestion())));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'serum');
    search.notifyListeners();
    await tester.pump();
    expect(search.searchController.text, 'serum');

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(search.searchController.text, 'toner');
  });
}
