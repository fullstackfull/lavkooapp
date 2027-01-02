import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/brand/screens/brands_screen.dart';
import 'package:syriapharmacy/features/brand/widgets/brand_register.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/screens/cart_screen.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/dashboard/screens/dashboard_screen.dart';
import 'package:syriapharmacy/features/home/screens/home_screens.dart';
import 'package:syriapharmacy/features/home/screens/view_all_product_screen.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/features/offline_payment/screens/offline_payment_screen.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';
import 'package:syriapharmacy/features/product/widgets/picture_wall.dart';
import 'package:syriapharmacy/features/wishlist/screens/wishlist_screen.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';
import 'the_whole_app.dart';
import 'the_apps_letters.dart';

/// The app was away for a while and everything is asked for again. What the customer chose, wrote and read stands meanwhile: over the
/// app's own dashboard, with the page they were on above it.
void main() {
  setUpAll(readTheAppsLetters);

  final DateTime noon = DateTime(2026, 5, 4, 12);
  late DateTime clock;
  late TheWholeApp app;
  late List<int> saved;

  setUp(() {
    clock = noon;
    HowFresh.now = () => clock;
    saved = <int>[12, 13];
  });
  tearDown(() => HowFresh.now = DateTime.now);

  Map<String, Object> address(int id) => <String, Object>{
        'id': id,
        'contact_person_name': 'Customer $id',
        'address_type': 'home',
        'address': 'Street $id',
        'city': 'City',
        'country': 'SA',
        'phone': '0500000000',
      };

  Future<void> open(WidgetTester tester) async {
    app = await TheWholeApp.of(tester,
        settings: <String, Object>{AppConstants.userLoginToken: 'token'});
    app.shop.answers[AppConstants.addressListUri] =
        (_) => <Object>[for (final int id in saved) address(id)];
    await ScreenHarness.open(tester,
        screen: const DashBoardScreen(pageIndex: 0),
        screenSize: const Size(420, 1400),
        providers: app.providers);
    await TheWholeApp.letItRun(tester);
  }

  /// Nothing of before counts as young: what [app] answers from now on is what the pages get.
  void askedAnew() {
    clock = clock.add(const Duration(seconds: 1));
    HowFresh.askAgain();
  }

  Future<void> comeBack(WidgetTester tester) async {
    HowFresh.follow(AppLifecycleState.paused);
    clock = clock.add(const Duration(minutes: 30));
    HowFresh.follow(AppLifecycleState.resumed);
    await tester.pump();
  }

  Future<void> show(WidgetTester tester, Widget page) async {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    await TheWholeApp.letItRun(tester);
  }

  group('the page of a transfer', () {
    late List<Map<String, dynamic>> orders;

    Future<void> openIt(WidgetTester tester, {int chosen = 0}) async {
      await open(tester);
      orders = <Map<String, dynamic>>[];
      app.shop.answers[AppConstants.offlinePayment] = (RequestOptions asked) {
        orders.add(Map<String, dynamic>.from(asked.data as Map));
        return const <String, Object>{'message': 'not now'};
      };
      final checkout = app.held<CheckoutController>()
        ..offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
          OfflineMethods.fromJson(const {
            'id': 4,
            'method_name': 'Bank',
            'status': 1,
            'method_fields': <Object>[],
            'method_informations': <Object>[
              {
                'customer_input': 'reference_number',
                'customer_placeholder': 'reference_number',
                'is_required': 1,
              },
            ],
          }),
        ])
        ..setOfflinePaymentMethodSelectedIndex(0)
        ..setAddressIndex(chosen);
      expect(checkout.addressIndex, chosen);
      await show(
          tester,
          OfflinePaymentScreen(
              payableAmount: 20, callback: (_, __, ___, ____) {}));
      await tester.enterText(find.byType(TextField).first, 'T-778899');
    }

    Future<void> send(WidgetTester tester) async {
      await tester.tap(find.text(words('en', 'proceed')));
      await TheWholeApp.letItRun(tester);
      expect(tester.takeException(), isNull);
    }

    Map<String, dynamic> written(Map<String, dynamic> order) =>
        json.decode(utf8.decode(base64.decode(order['method_informations'])))
            as Map<String, dynamic>;

    testWidgets('sends the order when the app came back without a connection',
        (tester) async {
      await openIt(tester);
      app.shop.isOutOfReach = true;
      await comeBack(tester);
      await TheWholeApp.letItRun(tester);
      await tester.runAsync(app.held<AddressController>().getAddressList);
      expect(find.text('T-778899'), findsOneWidget);

      app.shop.isOutOfReach = false;
      await send(tester);
      expect(orders.single['address_id'], '12');
      expect(written(orders.single), {'reference_number': 'T-778899'});
    });

    testWidgets('sends it while the addresses are still on their way',
        (tester) async {
      await openIt(tester);
      final Completer<void> hold = app.shop.hold = Completer<void>();
      await comeBack(tester);
      unawaited(app.held<AddressController>().getAddressList());
      await TheWholeApp.letItRun(tester);
      app.shop.hold = null;
      await send(tester);
      hold.complete();
      await TheWholeApp.letItRun(tester);
      expect(orders.single['address_id'], '12');
    });

    testWidgets(
        'sends it to the address that was chosen, wherever it stands now',
        (tester) async {
      await openIt(tester, chosen: 1);
      saved = <int>[21, 13, 12];
      await tester.runAsync(app.held<AddressController>().getAddressList);
      await send(tester);
      expect(orders.single['address_id'], '13');
      saved = <int>[13];
      await tester.runAsync(app.held<AddressController>().getAddressList);
      await send(tester);
      expect(orders.last['address_id'], '13');
    });

    testWidgets('asks for an address where the chosen one is there no more',
        (tester) async {
      await openIt(tester);
      saved = <int>[13];
      await tester.runAsync(app.held<AddressController>().getAddressList);
      await send(tester);
      expect(orders, isEmpty);
      expect(
          find.text(words('en', 'select_a_shipping_address')), findsOneWidget);
    });

    testWidgets('sends what is written now, not what an earlier try sent',
        (tester) async {
      await openIt(tester);
      await send(tester);
      await tester.pump(const Duration(seconds: 6));
      await tester.enterText(find.byType(TextField).first, 'T-1');
      await send(tester);
      expect([
        for (final order in orders) written(order)
      ], [
        {'reference_number': 'T-778899'},
        {'reference_number': 'T-1'},
      ]);
    });
  });

  testWidgets('the search among the favourites is asked for again, not dropped',
      (tester) async {
    await open(tester);
    app.shop.answers[AppConstants.getWishListUri] = (RequestOptions asked) {
      final String word = asked.uri.queryParameters['search'] ?? '';
      return <Object>[
        for (final (int id, String name) in const [(1, 'Rose'), (2, 'Mint')])
          if (name.contains(word))
            <String, Object>{
              'id': id,
              'product_id': id,
              'product_full_info': product(id, name),
            },
      ];
    };
    await show(tester, const WishListScreen());
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Rose');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await TheWholeApp.letItRun(tester);
    expect(find.text('Rose'), findsNWidgets(2));
    expect(find.text('Mint'), findsNothing);

    await comeBack(tester);
    await TheWholeApp.letItRun(tester);
    expect(find.text('Rose'), findsNWidgets(2));
    expect(find.text('Mint'), findsNothing);
  });

  testWidgets('the brands stand in the order that was chosen, as far as read',
      (tester) async {
    await open(tester);
    app.shop.answers['brands'] = (RequestOptions asked) {
      final int offset = int.parse(asked.uri.queryParameters['offset']!);
      return AShopOnTheNetwork.aPageOf(<Object>[
        for (final String name in offset == 1 ? ['Zeta', 'Beta'] : ['Alfa'])
          <String, Object>{
            'id': name.codeUnitAt(0),
            'name': name,
            'brand_products_count': name == 'Zeta' ? 9 : 1,
          },
      ], offset: offset, of: 3);
    };
    askedAnew();
    app.held<BrandController>().getBrandList(offset: 1);
    await TheWholeApp.letItRun(tester);
    await show(tester, const BrandsView());
    await tester.tap(find.text(words('en', BrandOrder.fromA.words)));
    await TheWholeApp.letItRun(tester);
    await tester.runAsync(app.held<BrandController>().getEveryBrand);
    await tester.pump();
    List<String> names() => [
          for (final brand in tester
              .widget<BrandRegister>(find.byType(BrandRegister))
              .brands)
            brand.name!,
        ];
    expect(names(), ['Alfa', 'Beta', 'Zeta']);

    final Completer<void> hold = app.shop.hold = Completer<void>();
    await comeBack(tester);
    await TheWholeApp.letItRun(tester);
    expect(names(), ['Alfa', 'Beta', 'Zeta'], reason: 'while it is asked');
    app.shop.hold = null;
    hold.complete();
    await TheWholeApp.letItRun(tester);
    expect(names(), ['Alfa', 'Beta', 'Zeta'], reason: 'once it is answered');
  });

  testWidgets('the wall of a kind of product stands with every part read',
      (tester) async {
    await open(tester);
    int price = 10;
    app.shop.answers['products/latest'] = (RequestOptions asked) {
      final int offset = int.parse(asked.uri.queryParameters['offset']!);
      return AShopOnTheNetwork.aPageOf(
          <Object>[product(offset, 'Cream $offset', price: price)],
          offset: offset, of: 2);
    };
    askedAnew();
    await show(tester,
        const ViewAllProductScreen(productType: ProductType.latestProduct));
    await tester.runAsync(() => app
        .held<ProductController>()
        .getAllProductModelByType(offset: 2, type: ProductType.latestProduct));
    await tester.pump();
    List<(String?, double?)> wall() => [
          for (final one
              in tester.widget<PictureWall>(find.byType(PictureWall)).products)
            (one.name, one.unitPrice),
        ];
    expect(wall(), [('Cream 1', 10.0), ('Cream 2', 10.0)]);

    price = 12;
    final Completer<void> hold = app.shop.hold = Completer<void>();
    await comeBack(tester);
    await TheWholeApp.letItRun(tester);
    expect(wall(), [('Cream 1', 10.0), ('Cream 2', 10.0)]);
    app.shop.hold = null;
    hold.complete();
    await TheWholeApp.letItRun(tester);
    expect(wall(), [('Cream 1', 12.0), ('Cream 2', 12.0)]);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('a further part of a kind waits for the first one that is late',
      (tester) async {
    await open(tester);
    app.shop.answers['products/latest'] = (RequestOptions asked) {
      final int offset = int.parse(asked.uri.queryParameters['offset']!);
      return AShopOnTheNetwork.aPageOf(
          <Object>[product(offset, 'Cream $offset')],
          offset: offset, of: 2);
    };
    askedAnew();
    final ProductController products = app.held<ProductController>();
    final Completer<void> late = app.shop.hold = Completer<void>();
    products.getAllProductModelByType(
        offset: 1, type: ProductType.latestProduct);
    await TheWholeApp.letItRun(tester);
    app.shop.hold = null;
    products.getAllProductModelByType(
        offset: 2, type: ProductType.latestProduct);
    await TheWholeApp.letItRun(tester);
    late.complete();
    await TheWholeApp.letItRun(tester);

    expect(products.allProductModel?.products?.map((one) => one.name),
        <String>['Cream 1', 'Cream 2']);
    expect(products.allProductModel?.offset, 2);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('nothing that was there is gone while the shop does not answer',
      (tester) async {
    await open(tester);
    final Map<String, Object> row = product(5, 'Serum');
    app.shop.answers.addAll({
      for (final String path in const <String>[
        'products/latest',
        'products/featured',
        'products/discounted-product',
        'products/just-for-you',
        'products/most-searching',
        'products/clearance-sale',
      ])
        path: (_) => AShopOnTheNetwork.aPageOf(<Object>[row]),
      AppConstants.getCartDataUri: (_) => <Object>[cartRow()],
      'banners': (_) => <Object>[
            for (int id = 1; id < 4; id++)
              <String, Object>{'id': id, 'banner_type': 'Main Banner'},
          ],
    });
    askedAnew();
    await tester.runAsync(() => HomePage.loadData(true));
    await TheWholeApp.letItRun(tester);

    final products = app.held<ProductController>();
    final banners = app.held<BannerController>()..setCurrentIndex(2);
    List<int?> there() => <int?>[
          products.latestProductModel?.products?.length,
          products.featuredProductModel?.products?.length,
          products.selectedProductModel?.products?.length,
          products.justForYouProductModel?.products?.length,
          products.mostSearchingProduct?.products?.length,
          products.clearanceProductModel?.products?.length,
          app.held<AddressController>().addressList?.length,
          app.held<CartController>().cartList.length,
          banners.mainBannerList?.length,
          banners.currentIndex,
        ];
    const List<int> all = <int>[1, 1, 1, 1, 1, 1, 2, 1, 3, 2];
    expect(there(), all);

    await show(tester, const CartScreen());
    expect(find.text('Vitamin C'), findsOneWidget);

    app.shop.isOutOfReach = true;
    final Completer<void> hold = app.shop.hold = Completer<void>();
    await comeBack(tester);
    expect(there(), all);
    expect(find.text('Vitamin C'), findsOneWidget, reason: 'the basket');
    await TheWholeApp.letItRun(tester);
    expect(there(), all);
    expect(find.text('Vitamin C'), findsOneWidget);
    hold.complete();
    await TheWholeApp.letItRun(tester);
    expect(there(), all, reason: 'no answer came');
    // The store of the pictures tidies up ten seconds after it was read.
    await tester.pump(const Duration(seconds: 11));
  });
}

Map<String, Object> product(int id, String name, {num price = 10}) =>
    <String, Object>{
      'id': id,
      'name': name,
      'slug': 'p-$id',
      'unit_price': price,
      'discount': 0,
      'current_stock': 5,
      'minimum_order_qty': 1,
    };

/// A row of the basket, as the server answers it.
Map<String, Object?> cartRow() => <String, Object?>{
      'id': 1,
      'product_id': 31,
      'name': 'Vitamin C',
      'seller': 'admin',
      'thumbnail': 'p.png',
      'seller_id': 1,
      'seller_is': 'admin',
      'image': 'p.png',
      'price': 10.0,
      'quantity': 2,
      'max_quantity': 10,
      'variant': '',
      'discount': 0.0,
      'discount_type': 'amount',
      'tax': 0.0,
      'tax_model': 'exclude',
      'tax_type': 'percent',
      'cart_group_id': 'admin-1',
      'shop_info': 'Shop',
      'shipping_cost': 0,
      'product_type': 'physical',
      'slug': 'vitamin-c',
      'minimum_order_amount_info': 0,
      'is_product_available': 1,
      'is_checked': 1,
      'applied_tax': 0.0,
      'applied_tax_type': 'percent',
      'shipping_cost_tax': 0.0,
      'product': <String, Object?>{
        ...product(31, 'Vitamin C'),
        'total_current_stock': 10,
      },
    };
