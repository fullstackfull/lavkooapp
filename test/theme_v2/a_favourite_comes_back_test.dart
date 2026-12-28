import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_heart.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/features/wishlist/domain/services/wishlist_service_interface.dart';
import 'package:syriapharmacy/features/wishlist/screens/wishlist_screen.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';

/// Keeps favourites as the shop does: one that is added stands first.
class _Shop implements WishlistServiceInterface {
  _Shop(this.kept);

  List<int> kept;

  @override
  Future<dynamic> add(int productID) async {
    kept = [productID, ...kept];
    return answered(const <String, dynamic>{});
  }

  @override
  Future<dynamic> delete(int productID) async {
    kept = [...kept]..remove(productID);
    return answered(const <String, dynamic>{});
  }

  @override
  Future<dynamic> getList({int? offset = 1}) => getWishList();

  @override
  Future<ApiResponseModel> getWishList(
          {int? offset = 1, String? search = ''}) async =>
      answered([
        for (final id in kept)
          {
            'id': id,
            'product_id': id,
            'product_full_info': {
              'id': id,
              'name': 'Cream $id',
              'slug': 'cream-$id',
              'unit_price': 20,
              'discount': 0,
              'current_stock': 5,
              'minimum_order_qty': 1,
            },
          },
      ]);
}

class _Customer extends LooseAuthService {
  @override
  bool isLoggedIn() => true;
}

void main() {
  late WishListController wishes;

  Future<void> open(WidgetTester tester, List<int> kept) async {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    wishes = WishListController(wishlistServiceInterface: _Shop(kept));

    await ScreenHarness.open(tester,
        screen: const WishListScreen(fromDashboard: true),
        locale: const Locale('en'),
        screenSize: const Size(390, 1400),
        providers: [
          ChangeNotifierProvider.value(value: wishes),
          ChangeNotifierProvider(
              create: (_) => AuthController(authServiceInterface: _Customer())),
          ChangeNotifierProvider(
              create: (_) => LocalizationController(
                  sharedPreferences: prefs, dioClient: null)),
          ChangeNotifierProvider(
              create: (_) => DynamicThemeController(
                  dynamicThemeServiceInterface: FakeThemeService())),
          ChangeNotifierProvider(
              create: (_) => BrandController(brandRepo: null)),
          ChangeNotifierProvider(
              create: (_) => CartController(cartServiceInterface: null)),
          ChangeNotifierProvider(
              create: (_) => ProductDetailsController(
                  productDetailsServiceInterface:
                      LooseProductDetailsService())),
        ]);
    await tester.pump(const Duration(seconds: 1));
  }

  Offset placeOf(WidgetTester tester, int id) =>
      tester.getTopLeft(find.text('Cream $id'));

  Future<void> takeAway(WidgetTester tester, int at) async {
    await tester.tap(find.byType(LavkooHeart).at(at));
    await tester.pumpAndSettle();
    await tester.tap(find.text(words('en', 'remove')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 6));
  }

  final undo = find.text(words('en', 'undo'));

  testWidgets('what was taken away leaves its niche empty, with a way back',
      (tester) async {
    await open(tester, [1, 2, 3]);
    final second = placeOf(tester, 2);
    final third = placeOf(tester, 3);
    expect(undo, findsNothing);

    await takeAway(tester, 1);
    expect(tester.takeException(), isNull);
    expect(wishes.addedIntoWish, [1, 3]);
    expect(find.text('2 items'), findsOneWidget);
    expect(placeOf(tester, 2), second);
    expect(placeOf(tester, 3), third, reason: 'the others stay where they are');

    await tester.tap(undo);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
    expect(wishes.addedIntoWish, [2, 1, 3]);
    expect(undo, findsNothing);
    expect(find.text('3 items'), findsOneWidget);
  });

  testWidgets('its name and its price lead to it, as its photograph does',
      (tester) async {
    await open(tester, [1, 2]);
    for (final told in [find.text('Cream 1'), find.text('Cream 2')]) {
      expect(
          find
              .descendant(of: find.byType(WayToProduct), matching: told)
              .hitTestable(),
          findsOneWidget);
    }
  });

  testWidgets('one place is offered at a time, the last one taken',
      (tester) async {
    await open(tester, [1, 2, 3]);
    await takeAway(tester, 0);
    await takeAway(tester, 1);

    expect(undo, findsOneWidget);
    expect(find.text('Cream 1'), findsNothing);
    expect(find.text('Cream 2'), findsOneWidget);
    expect(wishes.addedIntoWish, [3]);
  });

  testWidgets('the only one can come back too', (tester) async {
    await open(tester, [7]);
    await takeAway(tester, 0);
    expect(undo, findsOneWidget);
    expect(find.text(words('en', 'no_wishlist_product')), findsNothing);

    await wishes.getWishList('');
    await tester.pump(const Duration(seconds: 1));
    expect(undo, findsNothing, reason: 'the list was asked for anew');
    expect(find.text(words('en', 'no_wishlist_product')), findsOneWidget);
  });
}
