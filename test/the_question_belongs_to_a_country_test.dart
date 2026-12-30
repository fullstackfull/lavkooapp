import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'the_app_as_it_starts.dart';

/// One country tells and measures until a no, the other asks first.
class _TwoCountries extends TheShop {
  static Map<String, Object> ruleOf(Object? country) => <String, Object>{
        'ask': country == 'KW',
        'starts_before_the_answer': country == 'SA',
      };

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final ResponseBody answer =
        await super.fetch(options, requestStream, cancelFuture);
    if (!options.path.contains(AppConstants.configUri)) return answer;

    return ResponseBody.fromString(
        jsonEncode(<String, Object?>{
          ...TheShop.config,
          'sells_in_several_countries': true,
          'privacy_consent':
              ruleOf(options.headers[AppConstants.storefrontHeader]),
        }),
        200,
        headers: answer.headers);
  }
}

void main() {
  testWidgets(
      'the rule of a country that was left does not measure in the next one',
      (WidgetTester tester) async {
    final _TwoCountries shop = _TwoCountries();
    final TheAppAsItStarts app =
        await TheAppAsItStarts.on(tester, shop, device: <String, Object>{
      AppConstants.sellsInSeveralCountries: true,
      AppConstants.storefrontCountry: 'SA',
      AppConstants.privacyRule: jsonEncode(_TwoCountries.ruleOf('SA')),
    });
    final PrivacyConsent consent =
        PrivacyConsent(await SharedPreferences.getInstance());
    expect(app.storefronts.current.code, 'SA');
    expect(consent.mayMeasure, isTrue);

    // The next country never gets to say its rule.
    shop.outOfReach = true;
    final StorefrontCountry next = app.storefronts.available
        .firstWhere((StorefrontCountry one) => one.code == 'KW');
    await tester.runAsync(() => app.switcher.switchTo(next));
    expect(app.storefronts.current.code, 'KW');
    expect(consent.rule, isNull);
    expect(consent.mayMeasure, isFalse);
    await TheAppAsItStarts.letItRun(tester);
    expect(consent.mayMeasure, isFalse);
    await TheAppAsItStarts.outlastTheOpening(tester);
  });
}
