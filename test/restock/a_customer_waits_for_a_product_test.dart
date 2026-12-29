import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/domain/models/restock_product_model.dart';
import 'package:syriapharmacy/features/restock/domain/services/restock_service_interface.dart';
import 'package:syriapharmacy/features/restock/screens/restock_list_screen.dart';
import 'package:syriapharmacy/features/restock/widgets/glass_bell.dart';
import 'package:syriapharmacy/features/restock/widgets/restock_bottom_sheet.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';

Map<String, dynamic> _waitingFor(int id, String name,
        {String? variant, int stock = 0, bool hasKinds = true}) =>
    {
      'id': id,
      'variant': variant,
      'fcm_topic': 'news-of-$id',
      'product': {
        'id': id * 10,
        'name': name,
        'slug': 'product-$id',
        'unit_price': 20,
        'current_stock': stock,
        'minimum_order_qty': 1,
        if (hasKinds) ...{
          'colors_formatted': [
            {'name': 'Rose Gold', 'code': '#b76e79'}
          ],
          'choice_options': [
            {
              'name': 'choice_1',
              'title': 'Size',
              'options': ['30 ml', '50 ml']
            }
          ],
          'variation': [
            {'type': 'RoseGold-30ml', 'price': 20, 'qty': 7},
            {'type': 'RoseGold-50ml', 'price': 30, 'qty': stock},
          ],
        },
      },
    };

/// Holds the requests of a customer, a page of two at a time, and refuses to delete when it is told to.
class _Shop implements RestockServiceInterface {
  _Shop(this.requests);

  final List<Map<String, dynamic>> requests;
  final List<String> deleted = [];
  bool isRefusing = false;
  bool isSilent = false;

  static const int _page = 2;

  @override
  Future<ApiResponseModel> getRestockProductList(
      String offset, bool getAll) async {
    if (isSilent) return ApiResponseModel.withError('');
    final from = (int.parse(offset) - 1) * _page;

    return answered({
      'total_size': requests.length,
      'limit': '$_page',
      'offset': offset,
      'data': getAll ? requests : requests.skip(from).take(_page).toList(),
    });
  }

  @override
  Future<ApiResponseModel> deleteRestockProduct(
      String? type, String? id) async {
    if (isRefusing) return ApiResponseModel.withError('Not today');
    deleted.add('$type $id');
    return answered(const <String, dynamic>{});
  }

  @override
  Future<ApiResponseModel> reorder(String orderId) async =>
      answered(const <String, dynamic>{});
}

class _Customer extends LooseAuthService {
  @override
  bool isLoggedIn() => true;
}

void main() {
  AwaitedProduct awaited(Map<String, dynamic> json) =>
      AwaitedProduct.fromJson(json);

  group('what is waited for', () {
    test('is told in the words its kind is chosen by', () {
      expect(
          awaited(_waitingFor(1, 'Balm', variant: 'RoseGold-50ml')).kind, //
          ['Rose Gold', '50 ml']);
      expect(awaited(_waitingFor(1, 'Balm', hasKinds: false)).kind, isEmpty);
    });

    test('keeps the shop\'s own word where its kinds have changed since', () {
      expect(awaited(_waitingFor(1, 'Balm', variant: 'Blue-50ml')).kind,
          ['Blue-50ml']);
    });

    test('is back once enough of that very kind is there', () {
      bool isBack(int stock, {String? variant = 'RoseGold-50ml'}) =>
          awaited(_waitingFor(1, 'Balm', variant: variant, stock: stock))
              .isBack;

      expect(isBack(0), isFalse, reason: 'the small one is there, not this');
      expect(isBack(1), isTrue);
      expect(isBack(0, variant: null), isFalse);
      expect(isBack(3, variant: null), isTrue);
    });
  });

  group('a customer who waits no longer', () {
    late _Shop shop;
    late List<String> left;
    late RestockController restock;

    setUp(() async {
      shop = _Shop([
        _waitingFor(1, 'Balm'),
        _waitingFor(2, 'Cream'),
        _waitingFor(3, 'Serum'),
      ]);
      left = [];
      restock = RestockController(
          restockServiceInterface: shop,
          leaveTopic: (topic) async => left.add(topic));
      await restock.getRestockProductList(1);
    });

    test('is taken off the list of the shop and hears no more news', () async {
      final cream = restock.restockProductModel!.data!.last;

      expect(await restock.forget(cream), isTrue);
      expect(shop.deleted, [' 2']);
      expect(left, ['news-of-2']);
      expect(restock.restockProductModel!.data, contains(cream),
          reason: 'it stays to be seen going');

      restock.takeAway(cream);
      expect(restock.restockProductModel!.data!.single.id, 1);
      expect(restock.restockProductModel!.totalSize, 2);
      restock.takeAway(cream);
      expect(restock.restockProductModel!.totalSize, 2,
          reason: 'nothing goes twice');
    });

    testWidgets('goes on hearing the news when the shop said no',
        (tester) async {
      await ScreenHarness.open(tester, screen: const Scaffold());
      shop.isRefusing = true;

      expect(await restock.forget(restock.restockProductModel!.data!.first),
          isFalse);
      expect(await restock.forgetAll(), isFalse);
      await tester.pump();
      expect(left, isEmpty);
      expect(restock.restockProductModel!.data, hasLength(2));
      expect(find.text('Not today'), findsWidgets);
      await tester.pump(const Duration(seconds: 6));
    });

    test('leaves the news of those as well that were not on the screen yet',
        () async {
      expect(await restock.forgetAll(), isTrue);

      expect(shop.deleted, ['all null']);
      expect(left, ['news-of-1', 'news-of-2', 'news-of-3']);
      expect(restock.restockProductModel!.data, isEmpty);
    });
  });

  group('the list', () {
    Future<List<SingleChildWidget>> shopOf(_Shop shop,
        {bool isCustomer = true}) async {
      SharedPreferences.setMockInitialValues(const <String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      return [
        ChangeNotifierProvider(
            create: (_) => RestockController(
                restockServiceInterface: shop, leaveTopic: (_) async {})),
        ChangeNotifierProvider(
            create: (_) => AuthController(
                authServiceInterface:
                    isCustomer ? _Customer() : LooseAuthService())),
        ChangeNotifierProvider(
            create: (_) => LocalizationController(
                sharedPreferences: prefs, dioClient: null)),
        ChangeNotifierProvider(
            create: (_) => DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService())),
        ChangeNotifierProvider(create: (_) => BrandController(brandRepo: null)),
        ChangeNotifierProvider(
            create: (_) => WishListController(wishlistServiceInterface: null)),
        ChangeNotifierProvider(
            create: (_) => CartController(cartServiceInterface: null)),
        ChangeNotifierProvider(
            create: (_) => ProductDetailsController(
                productDetailsServiceInterface: LooseProductDetailsService())),
      ];
    }

    for (final language in const ['ar', 'en']) {
      testWidgets('lifts the glass off what is back, in $language',
          (tester) async {
        await ScreenHarness.open(tester,
            screen: const RestockListScreen(),
            locale: Locale(language),
            screenSize: const Size(390, 1200),
            providers: await shopOf(_Shop([
              _waitingFor(1, 'Balm', variant: 'RoseGold-50ml'),
              _waitingFor(2, 'Cream', variant: 'RoseGold-50ml', stock: 4),
            ])));
        await tester.pump(const Duration(seconds: 1));

        expect(tester.takeException(), isNull);
        expect(
            tester
                .widgetList<GlassBell>(find.byType(GlassBell))
                .map((bell) => bell.lifted),
            [0, 1]);
        expect(find.textContaining('50 ml'), findsNWidgets(2));
        expect(find.text(words(language, 'here_again')), findsOneWidget);
      });
    }

    testWidgets('asks on the board itself whether to stop, and keeps or goes',
        (tester) async {
      final shop = _Shop([_waitingFor(1, 'Balm'), _waitingFor(2, 'Cream')]);
      await ScreenHarness.open(tester,
          screen: const RestockListScreen(),
          screenSize: const Size(390, 1200),
          providers: await shopOf(shop));
      Future<void> touch(String word) async {
        await tester.tap(find.text(words('en', word)).first);
        for (var step = 0; step < 4; step++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
      }

      await tester.pump(const Duration(seconds: 1));
      await touch('stop_waiting');
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text(words('en', 'stop_waiting_note')), findsOneWidget);

      await touch('go_on_waiting');
      expect(find.text(words('en', 'stop_waiting_note')), findsNothing);
      expect(shop.deleted, isEmpty);

      await touch('stop_waiting');
      await touch('stop_waiting');
      expect(shop.deleted, [' 1']);
      expect(find.byType(GlassBell), findsOneWidget);
      expect(find.text('Cream'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('of a shop that does not answer offers to ask again',
        (tester) async {
      final shop = _Shop([_waitingFor(1, 'Balm')])..isSilent = true;
      await ScreenHarness.open(tester,
          screen: const RestockListScreen(), providers: await shopOf(shop));
      expect(find.byType(LavkooAskAgain), findsOneWidget);

      shop.isSilent = false;
      await tester.tap(find.text(words('en', 'RETRY')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GlassBell), findsOneWidget);
    });

    testWidgets('of somebody who waits for nothing says how one comes to it',
        (tester) async {
      await ScreenHarness.open(tester,
          screen: const RestockListScreen(),
          providers: await shopOf(_Shop([])));
      expect(find.byType(LavkooEmpty), findsOneWidget);
      expect(
          find.textContaining(words('en', 'request_restock')), findsOneWidget);
    });

    testWidgets('of a guest asks who they are and not the shop',
        (tester) async {
      await ScreenHarness.open(tester,
          screen: const RestockListScreen(),
          providers:
              await shopOf(_Shop([_waitingFor(1, 'Balm')]), isCustomer: false));
      expect(find.byType(GlassBell), findsNothing);
      expect(find.byType(LavkooAskAgain), findsNothing);
      expect(find.text(words('en', 'login')), findsWidgets);
    });
  });

  testWidgets('news that a product is back lifts the glass off it, once',
      (tester) async {
    await ScreenHarness.open(tester,
        screen: Scaffold(
            body: Align(
                alignment: Alignment.bottomCenter,
                child: RestockSheetWidget(
                    notificationBody: NotificationBody(
                        status: 'product_restocked', title: 'Balm')))));
    double lifted() => tester.widget<GlassBell>(find.byType(GlassBell)).lifted;

    expect(lifted(), 0, reason: 'the closed bell is seen first');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(lifted(), 1);
    expect(find.text('Balm'), findsOneWidget);
    expect(find.text(words('en', 'this_product_has_been_restock')),
        findsOneWidget);
  });
}
