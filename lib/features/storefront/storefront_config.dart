import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Whether the app has countries at all: a customer chooses one, and every request names it in `X-Storefront`.
///
/// The shop decides, with one switch in its panel, and says so in its configuration (`sells_in_several_countries`). What it said last is
/// what the app opens with. A shop that has never said goes by the build: off, unless it was made with
/// `--dart-define=GCC_STOREFRONTS_ENABLED=true`.
///
/// It never changes while the app is in use, because what was asked for under no country would then be dropped as another country's. A new
/// answer waits for the next opening, except on the first, where nothing has been shown or kept yet.
class StorefrontConfig {
  const StorefrontConfig._();

  static const bool isBuiltIn = bool.fromEnvironment('GCC_STOREFRONTS_ENABLED');

  static bool? _saidByTheShop;

  static bool get enabled => _saidByTheShop ?? isBuiltIn;

  /// Takes what the shop said last, before anything reads [enabled].
  static void openWith(SharedPreferences sharedPreferences) => _saidByTheShop =
      sharedPreferences.getBool(AppConstants.sellsInSeveralCountries);

  /// Keeps what the shop says now for the next opening. True when the app goes by it at once, which is where [nothingIsShownYet] and it is
  /// not what the app opened with.
  static bool hear(
    SharedPreferences sharedPreferences, {
    required bool sellsInSeveralCountries,
    required bool nothingIsShownYet,
  }) {
    sharedPreferences.setBool(
        AppConstants.sellsInSeveralCountries, sellsInSeveralCountries);
    if (!nothingIsShownYet || sellsInSeveralCountries == enabled) {
      return false;
    }
    _saidByTheShop = sellsInSeveralCountries;

    return true;
  }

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
  /// `default_country`, so that moving the default moves them with it, and the shop's own country while the server has named none.
  static StorefrontCountry _fallbackFor(SharedPreferences sharedPreferences) =>
      StorefrontCountry.fallbackAmong(
          StoredStorefronts(sharedPreferences).read());
}
