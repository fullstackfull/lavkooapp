import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/single_child_widget.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/maintenance/maintenance_screen.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_coupon_item_widget.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';
import 'the_app_as_it_starts.dart';

/// Arabic shows right to left and English left to right in the app (I1-16).
///
/// The app here is the app: `MyApp`, with its own router and its own language controller, started the way `main()` starts it and read on the
/// first screen it opens. `localization_direction_test` holds the controller and the list of languages. The second group is a sentence that
/// holds an amount: the sentence follows the language, and the amount alone keeps its own order.
void main() {
  const Map<String, ({String country, TextDirection direction})> languages =
      <String, ({String country, TextDirection direction})>{
    'ar': (country: 'SA', direction: TextDirection.rtl),
    'en': (country: 'US', direction: TextDirection.ltr),
  };

  TextDirection directionDrawn(WidgetTester tester, Finder text) => tester
      .renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)))
      .textDirection;

  group('the app', () {
    for (final MapEntry<String,
            ({String country, TextDirection direction})> language
        in languages.entries) {
      testWidgets(
          'in ${language.key} opens ${language.value.direction.name}, words and layout',
          (WidgetTester tester) async {
        await TheAppAsItStarts.on(tester, TheShop(), device: <String, Object>{
          AppConstants.languageCode: language.key,
          AppConstants.countryCode: language.value.country,
        });

        final Finder screen = find.byType(MaintenanceScreen);
        final Finder title =
            find.text(words(language.key, 'maintenance_title'));
        expect(Directionality.of(tester.element(screen)),
            language.value.direction);
        expect(title, findsOneWidget,
            reason: 'the words are the ones of the language');
        expect(directionDrawn(tester, title), language.value.direction);

        await TheAppAsItStarts.outlastTheOpening(tester);
      });
    }
  });

  group('the coupon of a shop', () {
    for (final MapEntry<String,
            ({String country, TextDirection direction})> language
        in languages.entries) {
      testWidgets(
          'in ${language.key} writes its smallest purchase ${language.value.direction.name}, with the amount in its own order',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.languageCode: language.key,
          AppConstants.countryCode: language.value.country,
        });
        final SharedPreferences preferences =
            await SharedPreferences.getInstance();
        await ScreenHarness.open(
          tester,
          screen: Scaffold(
            body: ShopCouponItem(
              coupons: Coupons(
                code: 'SAVE',
                couponType: 'discount_on_purchase',
                discountType: 'amount',
                discount: 10,
                minPurchase: 20,
                expireDatePlanText: '2027-01-01',
              ),
            ),
          ),
          locale: Locale(language.key),
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<LocalizationController>.value(
                value: LocalizationController(
                    sharedPreferences: preferences, dioClient: null)),
          ],
        );

        final String label = words(language.key, 'minimum_purchase_amount');
        final Finder sentence = find.textContaining(label);
        final String drawn = tester.widget<Text>(sentence).data!;

        expect(directionDrawn(tester, sentence), language.value.direction);
        expect(Directionality.of(tester.element(sentence)),
            language.value.direction);
        expect(drawn, startsWith('$label \u2066'),
            reason: 'the amount opens an isolate that reads left to right');
        expect(drawn, endsWith('\u2069'), reason: 'and closes it');
        expect(drawn, contains('75'));
      });
    }
  });
}
