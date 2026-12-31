import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/services/category_service_interface.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:syriapharmacy/features/search_product/screens/search_product_screen.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;

import 'a_shop_of_fakes.dart' show FakeThemeService;
import 'app_screen_harness.dart';

/// Has nothing of any name, and keeps what it was asked for.
class _Shop extends Fake implements SearchProductServiceInterface {
  final asked = <String>[];

  @override
  Future<ApiResponseModel> getSearchProductList(
      String query,
      String? categoryIds,
      String? brandIds,
      String? authorIds,
      String? publishingIds,
      String? sort,
      String? priceMin,
      String? priceMax,
      int offset,
      String? productType,
      {Map<String, String> further = const {}}) async {
    asked.add('$query $sort');
    return answered({
      'total_size': 0,
      'limit': 20,
      'offset': offset,
      'products': <Object>[]
    });
  }

  @override
  Future<ApiResponseModel> getSearchProductName(String name) async =>
      answered({'products': <Object>[]});

  @override
  List<String> getSavedSearchProductName() => const [];

  @override
  Future<void> saveSearchProductName(String searchAddress) async {}

  @override
  Future<bool> clearSavedSearchProductName() async => true;
}

class _NoDepartments extends Fake implements CategoryServiceInterface {}

/// A search opened over another one: each asks for what stands in its own field, and what is found under one is not lost for the other.
void main() {
  testWidgets('the field that is seen is the one that is asked for',
      (tester) async {
    final shop = _Shop();
    await ScreenHarness
        .open(tester, screen: const SearchScreen(words: 'toner'), providers: [
      ChangeNotifierProvider(
          create: (_) =>
              SearchProductController(searchProductServiceInterface: shop)),
      ChangeNotifierProvider(
          create: (_) =>
              CategoryController(categoryServiceInterface: _NoDepartments())),
      ChangeNotifierProvider(create: (_) => BrandController(brandRepo: null)),
      ChangeNotifierProvider(
          create: (_) => DynamicThemeController(
              dynamicThemeServiceInterface: FakeThemeService())),
    ]);
    await tester.pumpAndSettle();
    expect(shop.asked, ['toner default']);

    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const SearchScreen(words: 'serum')));
    await tester.pumpAndSettle();
    expect(shop.asked, ['toner default', 'serum default']);
    expect(find.widgetWithText(TextField, 'serum'), findsOneWidget);

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'toner'), findsOneWidget);
    expect(shop.asked, hasLength(2), reason: 'what was found is still there');
  });
}
