import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;

/// A notification touched while the app was closed opens its page with nothing behind it. Back from there is the front page, never an empty
/// screen and never an arrow that does nothing.
void main() {
  Future<GoRouter> open(WidgetTester tester, String first) async {
    final router = GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: first,
      routes: [
        GoRoute(
            path: RouterHelper.dashboardScreen,
            builder: (_, __) => const Text('home')),
        GoRoute(
            path: '/a-page',
            builder: (context, _) => TextButton(
                onPressed: () => LavkooPage.leave(context),
                child: const Text('leave'))),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('back from the page the app was opened on is the front page',
      (tester) async {
    await open(tester, '/a-page');

    await tester.tap(find.text('leave'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('back from a page opened over another is that other',
      (tester) async {
    final router = await open(tester, RouterHelper.dashboardScreen);
    router.push('/a-page');
    await tester.pumpAndSettle();

    await tester.tap(find.text('leave'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });
}
