import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// A1-20 and the seventh-market defect: a stored choice is resolved against the SERVER's list first, so a market the shop opened that this
/// build has never heard of is served rather than silently reverted.
void main() {
  Future<SharedPreferences> deviceWhere({
    String? chosen,
    String? serverAnswer,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (chosen != null) AppConstants.storefrontCountry: chosen,
      if (serverAnswer != null) AppConstants.storefrontList: serverAnswer,
    });

    return SharedPreferences.getInstance();
  }

  const String withJordan =
      '{"default_country":"SA","storefronts":[{"country":"SA","path":"/sa","currency":"SAR","sellable":true},{"country":"JO","path":"/jo","currency":"JOD","sellable":true}]}';

  test('a market only the server knows is the one resolved', () async {
    final SharedPreferences preferences =
        await deviceWhere(chosen: 'JO', serverAnswer: withJordan);

    final StorefrontCountry resolved = StorefrontConfig.resolve(preferences);

    expect(resolved.code, 'JO',
        reason:
            'the chooser offered it, the customer chose it and the server lists it: reverting to the default silently is the defect');
    expect(resolved.currency, 'JOD',
        reason:
            "the server's entry carries the market's money; a constant this build does not have cannot");
  });

  test("the server's entry wins over the build's constant for the same code",
      () async {
    const String saudiAsBrowseOnly =
        '{"default_country":"SA","storefronts":[{"country":"SA","path":"/sa","currency":"SAR","sellable":false,"stop_mode":"browse_only"}]}';
    final SharedPreferences preferences =
        await deviceWhere(chosen: 'SA', serverAnswer: saudiAsBrowseOnly);

    final StorefrontCountry resolved = StorefrontConfig.resolve(preferences);

    expect(resolved.code, 'SA');
    expect(resolved.sellable, isFalse,
        reason:
            'how a market is stopped is the server\'s to say, and the build\'s constant cannot know it');
  });

  test('a device that has never been online keeps the constants as the floor',
      () async {
    final SharedPreferences preferences = await deviceWhere(chosen: 'KW');

    expect(StorefrontConfig.resolve(preferences).code, 'KW',
        reason:
            'with no answer stored the build\'s own list is all there is, and it still answers');
  });
}
