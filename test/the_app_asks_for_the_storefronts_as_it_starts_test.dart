import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/maintenance/maintenance_screen.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'the_app_as_it_starts.dart';

/// The list is refreshed at start and on storefront change, and the last answer survives a cold start offline (I2-10.5), driven through the
/// app itself: `MyApp` over its own splash screen, router, switcher, controller, service and repository, and a network that remembers what
/// it was asked.
///
/// `storefront_list_refresh_over_the_recorded_answer_test` reads the answer field by field and pins the two lines that ask by the source.
/// Here nothing is read from the source: the app is started from its icon and from a link, and the network says whether it asked. The file
/// is right in both builds: with storefronts off the same starts ask for no list.
void main() {
  const Map<String, Object> aNewPhone = <String, Object>{
    AppConstants.languageCode: 'en',
    AppConstants.countryCode: 'US',
  };

  /// What the app holds about each market: the code, and whether it may sell. The shop's answer is the opposite of what this build knows.
  Map<String, bool> heldBy(TheAppAsItStarts app) => <String, bool>{
        for (final StorefrontCountry storefront in app.storefronts.available)
          storefront.code: app.storefronts.canSell(storefront),
      };
  const Map<String, bool> asTheShopAnswered = <String, bool>{
    'SA': false,
    'KW': true,
  };

  test('the answer the shop gives here has the keys of the recorded one', () {
    final Map<String, dynamic> shape = (jsonDecode(
            File('test/fixtures/customer_v1_shapes/storefronts.json')
                .readAsStringSync()) as Map<String, dynamic>)['shape']
        as Map<String, dynamic>;
    final Map<String, dynamic> entry = (shape['storefronts']
        as Map<String, dynamic>)['[]'] as Map<String, dynamic>;

    expect(TheShop.listOfStorefronts.keys.toSet(), shape.keys.toSet());
    for (final Object? storefront
        in TheShop.listOfStorefronts['storefronts']! as List<Object?>) {
      expect((storefront! as Map<String, Object?>).keys.toSet(),
          entry.keys.toSet());
    }
  });

  for (final (String how, String? link) in <(String, String?)>[
    ('from its icon, through the splash screen', null),
    (
      'from a link, which opens past the splash',
      RouterHelper.maintenanceScreen
    ),
  ]) {
    testWidgets('started $how, the app asks for the list once and keeps it',
        (WidgetTester tester) async {
      final TheShop shop = TheShop();
      final TheAppAsItStarts app = await TheAppAsItStarts.on(tester, shop,
          fromLink: link, device: aNewPhone);

      expect(find.byType(MaintenanceScreen), findsOneWidget,
          reason: 'the app has started');
      expect(shop.timesAskedForTheStorefronts, 1);
      expect(heldBy(app), asTheShopAnswered);

      await TheAppAsItStarts.outlastTheOpening(tester);
    }, skip: !StorefrontConfig.enabled);

    testWidgets('started $how with storefronts off, the app asks for no list',
        (WidgetTester tester) async {
      final TheShop shop = TheShop();
      await TheAppAsItStarts.on(tester, shop,
          fromLink: link, device: aNewPhone);

      expect(find.byType(MaintenanceScreen), findsOneWidget,
          reason: 'the app has started');
      expect(shop.timesAskedForTheStorefronts, 0);

      await TheAppAsItStarts.outlastTheOpening(tester);
    }, skip: StorefrontConfig.enabled);
  }

  testWidgets('a change of storefront asks for the list again',
      (WidgetTester tester) async {
    final TheShop shop = TheShop();
    final TheAppAsItStarts app =
        await TheAppAsItStarts.on(tester, shop, device: aNewPhone);
    expect(app.storefronts.current.code, 'SA');

    final StorefrontSwitch? moved = await tester
        .runAsync(() => app.switcher.switchTo(app.storefronts.available.last));

    expect(moved, StorefrontSwitch.switched);
    expect(app.storefronts.current.code, 'KW');
    expect(shop.timesAskedForTheStorefronts, 2,
        reason: 'once at the start and once for the change');

    await TheAppAsItStarts.outlastTheOpening(tester);
  }, skip: !StorefrontConfig.enabled);

  testWidgets(
      'started again with no network, the app still holds the last answer',
      (WidgetTester tester) async {
    final TheShop shop = TheShop();
    await TheAppAsItStarts.on(tester, shop, device: aNewPhone);
    await TheAppAsItStarts.outlastTheOpening(tester);

    shop
      ..outOfReach = true
      ..asked.clear();
    final TheAppAsItStarts offline = await TheAppAsItStarts.on(tester, shop);

    expect(shop.asked, isNotEmpty, reason: 'the start did ask');
    expect(heldBy(offline), asTheShopAnswered);

    await TheAppAsItStarts.outlastTheOpening(tester);
  }, skip: !StorefrontConfig.enabled);
}
