import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// GCC storefronts ship dark: nothing reads the stored choice or sends `X-Storefront` unless the
/// build is made with `--dart-define=GCC_STOREFRONTS_ENABLED=true`.
class StorefrontConfig {
  static const bool enabled =
      bool.fromEnvironment('GCC_STOREFRONTS_ENABLED', defaultValue: false);

  static StorefrontCountry resolve(SharedPreferences sharedPreferences) {
    final Object? storedCode =
        sharedPreferences.get(AppConstants.storefrontCountry);
    if (storedCode is! String) {
      return _fallbackFor(sharedPreferences);
    }

    final String normalizedCode = storedCode.trim().toUpperCase();

    // THE SERVER'S LIST FIRST, the build's constants second (A1-20). The app used to resolve a stored choice against its own six
    // constants alone, so a market the shop opened that this build had never heard of was listed by the chooser, chosen, stored -- and
    // then silently not served, because `all` did not contain it. The server's own entry carries that market's currency and how it is
    // stopped, which is more than a constant can say about a market added after the build; the constants stay as the floor for a device
    // that has never been online.
    for (final StorefrontCountry listed
        in StoredStorefronts(sharedPreferences).read()) {
      if (listed.code == normalizedCode) {
        return listed;
      }
    }

    return StorefrontCountry.all.firstWhere(
      (storefront) => storefront.code == normalizedCode,
      orElse: () => _fallbackFor(sharedPreferences),
    );
  }

  /// The storefront a customer is on while they have chosen none this app can honour: the one the server's last answer named its
  /// `default_country`, so that moving the default moves them with it, and Saudi Arabia while the server has named none.
  static StorefrontCountry _fallbackFor(SharedPreferences sharedPreferences) =>
      StorefrontCountry.fallbackAmong(
          StoredStorefronts(sharedPreferences).read());
}
