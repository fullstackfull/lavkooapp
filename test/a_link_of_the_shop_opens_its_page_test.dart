import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/data/services/deep_link_resolver.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/deep_link/launch_link.dart';
import 'package:syriapharmacy/features/deep_link/screens/deep_link_gateway_screen.dart';
import 'package:syriapharmacy/features/deep_link/shop_paths.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart';

/// A link of the shop's website opens the page of the app that shows the same, with everything the link asks for.
void main() {
  Uri link(String path) => Uri.parse('https://lavkoo.com$path');

  group('what the phone hands over', () {
    final String manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

    test('is what the app has a page for, on every market', () {
      // The address of `/go/` is no market, though it has two letters.
      final RegExp ofAMarket = RegExp(r'^/(?!go/)[a-z]{2}/');
      final Set<String> markets =
          RegExp('android:pathPrefix="((/[a-z]{2})/[^"]*)"')
              .allMatches(manifest)
              .where((match) => ofAMarket.hasMatch(match.group(1)!))
              .map((match) => match.group(2)!)
              .toSet();
      expect(markets, containsAll(['/sa', '/ae', '/kw', '/qa', '/bh', '/om']));

      for (final String market in ['', ...markets]) {
        final Set<String> claimed =
            RegExp('android:pathPrefix="$market(/[^"]*)"')
                .allMatches(manifest)
                .map((match) => match.group(1)!)
                .where((path) => !ofAMarket.hasMatch(path))
                .toSet();

        expect(claimed, ShopPaths.claimed.toSet(), reason: market);
      }
    });

    test('is known when it would be handed back', () {
      for (final String path in ['/', '/track-order/result', '/ae/products']) {
        expect(ShopPaths.isClaimed(link(path)), isTrue, reason: path);
      }
      for (final String path in ['/checkout', '/category', '/ae/checkout']) {
        expect(ShopPaths.isClaimed(link(path)), isFalse, reason: path);
      }
    });
  });

  group('what an address says by itself', () {
    for (final (String path, String said) in <(String, String)>[
      ('/products?data_from=best-selling', 'collection best_selling'),
      ('/products?name=balm&data_from=search', 'search balm'),
      ('/products?category_id=44&data_from=category', 'category 44'),
      ('/ae/featured-products', 'collection featured'),
      ('/searched-products?name=oil', 'search oil'),
      ('/shop-cart', 'cart'),
      ('/p/ramadan', 'page ramadan'),
      ('/flash-deals/3', 'campaign 3'),
    ]) {
      test(path, () {
        final ThemeAction action = ShopPaths.actionOf(link(path))!;

        expect(
            [
              action.type,
              action.collection ?? action.query ?? action.slug ?? action.id
            ].nonNulls.join(' '),
            said);
      });
    }

    test('and a category it names is for the shop to find', () {
      expect(ShopPaths.actionOf(link('/category/vitamins')), isNull);
    });
  });

  group('the order of a letter', () {
    test('is read with the telephone it was placed with', () {
      final ResolvedDeepLink order = DeepLinkResolver.orderOf(link(
          '/track-order/result?order_id=100234&phone_number=%2B15555550100'))!;

      expect(order.target, 'order_tracking');
      expect(order.parameter, '100234');
      expect(order.phone, '+15555550100');
    });

    test('is not made up where the link names none', () {
      expect(DeepLinkResolver.orderOf(link('/track-order/result')), isNull);
      expect(DeepLinkResolver.orderOf(link('/product/x?order=7')), isNull);
    });
  });

  group('the gateway', () {
    tearDown(() async {
      LaunchLink.isStarting = false;
      LaunchLink.take();
      await di.sl.reset();
    });

    Future<void> open(
        WidgetTester tester, String path, ResolvedDeepLink answer) async {
      di.sl.registerSingleton<DeepLinkResolver>(_Answers(answer));
      Widget said(GoRouterState state) =>
          Text('${state.uri.path} ${state.uri.queryParameters}',
              textDirection: TextDirection.ltr);
      await tester.pumpWidget(MultiProvider(
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<AuthController>(
              create: (_) => AuthController(authServiceInterface: _Guest())),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            navigatorKey: navigatorKey,
            initialLocation: '/gate',
            routes: <RouteBase>[
              GoRoute(
                  path: '/gate',
                  builder: (_, __) => DeepLinkGatewayScreen(link: path)),
              for (final String page in <String>[
                RouterHelper.dashboardScreen,
                RouterHelper.trackOrder,
                RouterHelper.brandCategoryScreen,
                RouterHelper.searchScreen,
                RouterHelper.identityScreen,
              ])
                GoRoute(path: page, builder: (_, state) => said(state)),
            ],
          ),
        ),
      ));
      for (int frame = 0; frame < 12; frame++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    testWidgets('opens the page that follows an order, with both values',
        (tester) async {
      await open(
          tester,
          '/track-order/result?order_id=7&phone_number=5555550100',
          const ResolvedDeepLink(
              target: 'order_tracking', parameter: '7', phone: '5555550100'));

      expect(
          find.text(
              '${RouterHelper.trackOrder} {order_id: 7, phone_number: 5555550100}'),
          findsOneWidget);
    });

    testWidgets('opens a category the shop found by its name', (tester) async {
      await open(
          tester,
          '/category/vitamins',
          const ResolvedDeepLink(
              target: 'web',
              webUrl: 'https://lavkoo.com/category/vitamins',
              action: ThemeAction(
                  type: 'category', id: 44, slug: 'vitamins', label: 'Vita')));

      expect(find.textContaining(RouterHelper.brandCategoryScreen),
          findsOneWidget);
      expect(find.textContaining('44'), findsOneWidget);
    });

    testWidgets('opens a person the shop found by their address',
        (tester) async {
      await open(tester, 'https://lavkoo.com/creators/noor',
          const ResolvedDeepLink(target: 'identity', parameter: 'noor'));

      expect(find.textContaining(RouterHelper.identityScreen), findsOneWidget);
      expect(find.textContaining('slug: noor'), findsOneWidget);
    });

    testWidgets('keeps what a list of products is asked for', (tester) async {
      await open(
          tester,
          '/products?name=balm',
          const ResolvedDeepLink(
              target: 'product_list',
              webUrl: 'https://lavkoo.com/products?name=balm',
              action: ThemeAction(type: 'collection', collection: 'all')));

      expect(find.text('${RouterHelper.searchScreen} {words: balm}'),
          findsOneWidget);
    });
  });

  group('a link that starts the app', () {
    tearDown(() {
      LaunchLink.isStarting = false;
      LaunchLink.take();
    });

    test('waits, and a start without one does not', () {
      LaunchLink.hold(link('/?theme_preview=x'));
      expect(LaunchLink.waits, isFalse);

      LaunchLink.hold(link('/brand/nivea?x=1'));
      expect(LaunchLink.waits, isTrue);
      expect(ShopPaths.within(LaunchLink.take()!), '/brand/nivea?x=1');
      expect(LaunchLink.waits, isFalse);
    });
  });
}

class _Answers implements DeepLinkResolver {
  _Answers(this.answer);

  final ResolvedDeepLink answer;

  @override
  Future<ResolvedDeepLink> resolve(Uri uri) async => answer;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Guest implements AuthServiceInterface {
  @override
  bool isLoggedIn() => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
