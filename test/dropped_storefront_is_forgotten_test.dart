import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/stale_storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// I2-10.6: a stored storefront the server no longer lists is forgotten and reported, instead of being served silently.
///
/// Small check of the code-completion phase: it drives the decision itself. The screen that shows the message, and a run against a real
/// server answer, are the verification phase's.
void main() {
  SharedPreferences.setMockInitialValues(<String, Object>{});

  Future<SharedPreferences> deviceWhere({
    required String? chosen,
    required String? serverAnswer,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (chosen != null) AppConstants.storefrontCountry: chosen,
      if (serverAnswer != null) AppConstants.storefrontList: serverAnswer,
    });

    return SharedPreferences.getInstance();
  }

  /// The shape the device stores, which is the shape the server answers and `StoredStorefronts` writes: a `storefronts` list of entries
  /// keyed `country`, `path`, `currency`, `sellable`, with `default_country` naming the fallback.
  String answerListing(List<String> codes) {
    final String entries = codes
        .map((String code) =>
            '{"country":"$code","path":"/${code.toLowerCase()}","currency":"${code == 'SA' ? 'SAR' : 'KWD'}","sellable":true}')
        .join(',');

    return '{"default_country":"SA","storefronts":[$entries]}';
  }

  test('a choice the server still lists is left alone', () async {
    final SharedPreferences preferences = await deviceWhere(
      chosen: 'KW',
      serverAnswer: answerListing(<String>['SA', 'KW']),
    );
    final StaleStorefrontChoice stale =
        StaleStorefrontChoice(preferences, enabled: true);

    expect(stale.theDroppedChoice(), isNull);
    expect(await stale.forgetIfTheServerNoLongerListsIt(), isNull);
    expect(preferences.getString(AppConstants.storefrontCountry), 'KW');
  });

  test('a choice the server has stopped listing is forgotten and named',
      () async {
    final SharedPreferences preferences = await deviceWhere(
      chosen: 'KW',
      serverAnswer: answerListing(<String>['SA']),
    );
    final StaleStorefrontChoice stale =
        StaleStorefrontChoice(preferences, enabled: true);

    final StorefrontCountry? dropped =
        await stale.forgetIfTheServerNoLongerListsIt();

    expect(dropped?.code, 'KW',
        reason: 'the customer has to be told WHICH market went away');
    expect(preferences.getString(AppConstants.storefrontCountry), isNull,
        reason:
            'the stored choice must be cleared, or the headers keep naming a market the shop does not serve');
    expect(stale.theStorefrontTheyMoveTo().code, 'SA',
        reason: 'they move to the storefront the server names as its default');
  });

  test('an answer that never came is not a statement that a market closed',
      () async {
    final SharedPreferences preferences =
        await deviceWhere(chosen: 'KW', serverAnswer: null);
    final StaleStorefrontChoice stale =
        StaleStorefrontChoice(preferences, enabled: true);

    expect(stale.theDroppedChoice(), isNull);
    expect(preferences.getString(AppConstants.storefrontCountry), 'KW',
        reason:
            'clearing on an empty list would throw away a choice because of a failed request');
  });

  test('it is inert while storefronts ship dark', () async {
    final SharedPreferences preferences = await deviceWhere(
      chosen: 'KW',
      serverAnswer: answerListing(<String>['SA']),
    );

    expect(StorefrontConfig.enabled, isFalse,
        reason: 'this build ships with storefronts off');
    expect(StaleStorefrontChoice(preferences).theDroppedChoice(), isNull);
    expect(preferences.getString(AppConstants.storefrontCountry), 'KW');
    // Only a build with storefronts OFF can say what the off state does, and the whole suite is run twice -- once with
    // GCC_STOREFRONTS_ENABLED=true -- so this case belongs to the dark run and is skipped in the lit one.
  }, skip: StorefrontConfig.enabled);
}
