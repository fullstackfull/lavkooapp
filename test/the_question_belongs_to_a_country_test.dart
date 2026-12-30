import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/main.dart';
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

  for (final (bool yes, String word) in const <(bool, String)>[
    (false, 'refused'),
    (true, 'accepted'),
  ]) {
    testWidgets('every request says $word in each country the customer goes to',
        (WidgetTester tester) async {
      final _TwoCountries shop = _TwoCountries();
      final TheAppAsItStarts app =
          await TheAppAsItStarts.on(tester, shop, device: <String, Object>{
        AppConstants.sellsInSeveralCountries: true,
        AppConstants.storefrontCountry: 'KW',
        AppConstants.privacyRule: jsonEncode(_TwoCountries.ruleOf('KW')),
        AppConstants.privacyAnswer: jsonEncode(<String, Object>{
          'yes': yes,
          'at': DateTime.now().toUtc().toIso8601String(),
        }),
      });
      di.sl.registerSingleton<DioClient>(app.client);
      addTearDown(() => di.sl.unregister<DioClient>());
      final PrivacyConsent consent =
          PrivacyConsent(await SharedPreferences.getInstance());

      /// What was said to the country the customer is in by then.
      Future<Set<Object?>> saidWhile(Future<Object?> Function() what) async {
        shop.asked.clear();
        await tester.runAsync(what);
        await TheAppAsItStarts.letItRun(tester);
        expect(shop.asked, isNotEmpty);

        return <Object?>{
          for (final RequestOptions one in shop.asked)
            if (one.headers[AppConstants.storefrontHeader] ==
                app.storefronts.current.code)
              one.headers['X-Privacy-Consent']
        };
      }

      Future<Object?> config() =>
          Provider.of<SplashController>(Get.context!, listen: false)
              .initConfig(Get.context!, null, null);
      Future<Object?> anything() => app.client.get('/api/v1/anything');

      expect(await saidWhile(anything), <Object?>{word});
      for (final String country in const <String>['SA', 'KW']) {
        final StorefrontCountry next = app.storefronts.available
            .firstWhere((StorefrontCountry one) => one.code == country);
        // Until the country has said its rule only a no is told: it may be one that measures until it hears a no.
        final Object? meanwhile = yes ? null : word;
        expect(
            await saidWhile(() async {
              await app.switcher.switchTo(next);
              await anything();
            }),
            <Object?>{meanwhile});
        expect(consent.rule, isNull);
        expect(consent.mayMeasure, isFalse);

        expect((await saidWhile(config)).first, meanwhile,
            reason: 'what is asked after the rule was heard says $word');
        expect(consent.rule, isNotNull);
        expect(consent.mayMeasure, yes);
        expect(await saidWhile(anything), <Object?>{word});
        expect(await saidWhile(config), <Object?>{word});
      }
      await TheAppAsItStarts.outlastTheOpening(tester);
    });
  }
}
