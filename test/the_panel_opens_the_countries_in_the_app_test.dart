import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/features/maintenance/maintenance_screen.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'the_app_as_it_starts.dart';

/// The owner turns several countries on or off in the panel, and the app follows without a new build. It took a build of its own, so a shop
/// that opened a second country sold there on its website and in no app.
void main() {
  const Map<String, Object> aNewPhone = <String, Object>{
    AppConstants.languageCode: 'en',
    AppConstants.countryCode: 'US',
  };

  /// The country each request of a start named, null where it named none.
  Set<Object?> namedBy(TheShop shop, {required String to}) => <Object?>{
        for (final request in shop.asked)
          if (request.path.contains(to))
            request.headers[AppConstants.storefrontHeader],
      };

  Future<void> start(WidgetTester tester, TheShop shop,
      {AppDatabase? kept,
      String? fromLink,
      Map<String, Object>? device}) async {
    shop.asked.clear();
    await TheAppAsItStarts.on(tester, shop,
        kept: kept, fromLink: fromLink, device: device);
    expect(find.byType(MaintenanceScreen), findsOneWidget,
        reason: 'the app has started');
    await TheAppAsItStarts.outlastTheOpening(tester);
  }

  for (final (String how, String? link) in <(String, String?)>[
    ('from its icon', null),
    ('from a link', RouterHelper.maintenanceScreen),
  ]) {
    testWidgets('opened for the first time $how, the app has them at once',
        (WidgetTester tester) async {
      final TheShop shop = TheShop()..sellsInSeveralCountries = true;

      await start(tester, shop, fromLink: link, device: aNewPhone);

      expect(StorefrontConfig.enabled, isTrue);
      expect(namedBy(shop, to: AppConstants.configUri), <Object?>{null},
          reason: 'nobody had said there were several when it was asked');
      expect(namedBy(shop, to: storefrontsUri), <Object?>{'SA'});
    }, skip: StorefrontConfig.isBuiltIn);
  }

  testWidgets('a phone that knows the shop follows the panel as it next opens',
      (WidgetTester tester) async {
    final TheShop shop = TheShop()..sellsInSeveralCountries = false;
    final AppDatabase kept = TheAppAsItStarts.anEmptyDatabase();
    await start(tester, shop, kept: kept, device: aNewPhone);

    for (final (bool panel, bool here, bool next) in <(bool, bool, bool)>[
      (true, false, true),
      (false, true, false),
    ]) {
      shop.sellsInSeveralCountries = panel;
      await start(tester, shop, kept: kept);
      expect(StorefrontConfig.enabled, here,
          reason: 'what was asked for so far is not thrown away');

      await start(tester, shop, kept: kept);
      expect(StorefrontConfig.enabled, next);
      expect(shop.timesAskedForTheStorefronts, next ? 1 : 0);
      expect(namedBy(shop, to: AppConstants.configUri),
          <Object?>{next ? 'SA' : null});
    }
  });

  testWidgets('with no network it opens as the shop said last',
      (WidgetTester tester) async {
    final TheShop shop = TheShop()..sellsInSeveralCountries = true;
    final AppDatabase kept = TheAppAsItStarts.anEmptyDatabase();
    await start(tester, shop, kept: kept, device: aNewPhone);

    shop.outOfReach = true;
    await start(tester, shop, kept: kept);

    expect(StorefrontConfig.enabled, isTrue);
    expect(namedBy(shop, to: AppConstants.configUri), <Object?>{'SA'});
  });

  testWidgets(
      'a server that says nothing about it leaves the app as it was built',
      (WidgetTester tester) async {
    await start(tester, TheShop(), device: aNewPhone);

    expect(StorefrontConfig.enabled, StorefrontConfig.isBuiltIn);
  });
}
