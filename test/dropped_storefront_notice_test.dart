import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service_interface.dart';
import 'package:syriapharmacy/features/storefront/stale_storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/features/storefront/widgets/dropped_storefront_notice.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

/// I2-10.6, the half that was missing: the customer is TOLD when the shop closes the market they had chosen.
///
/// `dropped_storefront_is_forgotten_test.dart` measures the forgetting -- the stored choice is cleared and the market is reported. This
/// measures what the customer sees, which until 2026-12-04 was nothing at all: `droppedStorefront` had no reader in `lib/`.
///
/// The drop is driven through the real path every time: a server that answers a list, the stored choice read against that list, and
/// `StorefrontController.refresh()`. Nothing sets `droppedStorefront` by hand.
class _ServerThatListed implements StorefrontServiceInterface {
  _ServerThatListed(this._preferences, this._listed);

  final SharedPreferences _preferences;
  final List<StorefrontCountry> _listed;

  @override
  Future<bool> refreshStorefronts() async {
    await StoredStorefronts(_preferences).save(_listed);

    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// A controller that has just asked the server, with [chosen] stored and [listed] the answer.
  Future<StorefrontController> askedTheServer({
    required String chosen,
    required List<StorefrontCountry> listed,
    bool enabled = true,
  }) async {
    SharedPreferences.setMockInitialValues(
        <String, Object>{AppConstants.storefrontCountry: chosen});
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    final StorefrontController controller = StorefrontController(
      storefrontServiceInterface: _ServerThatListed(preferences, listed),
      storefrontChoice: StorefrontChoice(preferences, enabled: enabled),
      staleChoice: StaleStorefrontChoice(preferences, enabled: enabled),
    );

    await controller.refresh();

    return controller;
  }

  Future<void> pump(WidgetTester tester, StorefrontController controller,
      {bool enabled = true}) async {
    await tester.pumpWidget(ChangeNotifierProvider<StorefrontController>.value(
      value: controller,
      child: MaterialApp(
        localizationsDelegates: appLocalizations,
        home: Scaffold(
          body: DroppedStorefrontNotice(
              enabled: enabled, child: const Text('the home screen')),
        ),
      ),
    ));

    // The notice opens its sheet after the frame it saw the drop in, and the sheet has its own transition.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  String theSentence({required String closed, required String open}) =>
      words('en', 'storefront_dropped_body')
          .replaceAll('{closed}', words('en', 'storefront_name_$closed'))
          .replaceAll('{open}', words('en', 'storefront_name_$open'));

  testWidgets('names the market that closed and the one they are in now',
      (WidgetTester tester) async {
    final StorefrontController controller = await askedTheServer(
      chosen: 'KW',
      listed: <StorefrontCountry>[StorefrontCountry.saudiArabia],
    );

    await pump(tester, controller);

    expect(find.text(words('en', 'storefront_dropped_title')), findsOneWidget);
    expect(find.text(theSentence(closed: 'kw', open: 'sa')), findsOneWidget,
        reason:
            'the app\'s own words from the language file, with both markets named -- a customer told "your market closed" and not which '
            'one they are in now still does not know what their prices and cart are');
    expect(find.text('the home screen'), findsOneWidget,
        reason: 'the notice draws its child unchanged');
  });

  testWidgets(
      'names the market the server made its default, not always Saudi Arabia',
      (WidgetTester tester) async {
    final StorefrontController controller = await askedTheServer(
      chosen: 'KW',
      listed: <StorefrontCountry>[
        const StorefrontCountry(
            code: 'AE', path: '/ae', currency: 'AED', isDefault: true),
      ],
    );

    await pump(tester, controller);

    expect(find.text(theSentence(closed: 'kw', open: 'ae')), findsOneWidget);
  });

  testWidgets('is said once: acknowledged when it closes, and not said again',
      (WidgetTester tester) async {
    final StorefrontController controller = await askedTheServer(
      chosen: 'KW',
      listed: <StorefrontCountry>[StorefrontCountry.saudiArabia],
    );

    await pump(tester, controller);
    await tester.tap(find.text(words('en', 'ok')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(words('en', 'storefront_dropped_title')), findsNothing);
    expect(controller.droppedStorefront, isNull,
        reason:
            'the drop is acknowledged, which is what stops it being said again on the next rebuild');

    // The real next rebuild: the app asks the server again. The choice is already cleared from the device, so there is nothing to drop
    // a second time and nothing to say.
    await controller.refresh();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(words('en', 'storefront_dropped_title')), findsNothing);
  });

  testWidgets('says nothing when the shop still lists the market they chose',
      (WidgetTester tester) async {
    final StorefrontController controller = await askedTheServer(
      chosen: 'KW',
      listed: <StorefrontCountry>[
        StorefrontCountry.saudiArabia,
        StorefrontCountry.kuwait,
      ],
    );

    await pump(tester, controller);

    expect(find.text(words('en', 'storefront_dropped_title')), findsNothing);
    expect(find.text('the home screen'), findsOneWidget);
  });

  testWidgets(
      'says nothing when the storefront machinery is off, because nothing was dropped',
      (WidgetTester tester) async {
    final StorefrontController controller = await askedTheServer(
      chosen: 'KW',
      listed: <StorefrontCountry>[StorefrontCountry.saudiArabia],
      enabled: false,
    );

    await pump(tester, controller);

    expect(find.text(words('en', 'storefront_dropped_title')), findsNothing,
        reason:
            'nothing is read, cleared or reported with the flag off, so there is nothing to tell');
  });

  testWidgets(
      'and in the build that ships it does not even look, so a tree with no storefront controller is safe',
      (WidgetTester tester) async {
    // No provider at all, which is the hazard this guard exists for: `context.watch` in a dark build would throw
    // ProviderNotFoundException and take the whole dashboard down. The dashboard's own maintenance read is guarded the same way.
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: appLocalizations,
      home: const Scaffold(
        body: DroppedStorefrontNotice(
            enabled: false, child: Text('the home screen')),
      ),
    ));

    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('the home screen'), findsOneWidget);
  });

  /// The notice can only tell a customer who reaches a screen that holds it. Read from the source because building the whole dashboard
  /// in a test needs the service locator, the drawer and the config -- and because the thing worth pinning is the MOUNT: this half was
  /// missing for a round not for want of a widget but for want of a caller.
  test('the dashboard mounts it around the screens it shows', () {
    final String dashboard =
        File('lib/features/dashboard/screens/dashboard_screen.dart')
            .readAsStringSync();

    expect(dashboard, contains('DroppedStorefrontNotice('),
        reason:
            'the dashboard is where the customer is when the splash has moved them');
    expect(
      RegExp(r'body:\s*DroppedStorefrontNotice\(\s*child:\s*IndexedStack\(')
          .hasMatch(dashboard),
      isTrue,
      reason:
          'it wraps the screens rather than replacing them, so the layout is the one it was',
    );
  });
}
