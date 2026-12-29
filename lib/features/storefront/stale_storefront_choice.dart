import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// A storefront this customer chose that the server no longer lists: forget it, and say so (I2-10.6).
///
/// `StorefrontConfig.resolve()` falls back when the stored code is one this build does not know, and the fallback is silent — which was
/// right while the only way to hold an unknown code was an older build. It is wrong for the case this exists for: the shop CLOSES a market
/// the customer had chosen. The code is still a market this build knows, so `resolve()` keeps answering it, the headers keep naming it, and
/// the customer goes on browsing a storefront the shop does not serve any more, with no word about it.
///
/// So the stored choice is checked against the server's own last answer, not against the build's list of countries:
///
///  * **listed** — nothing happens, which is every customer on every ordinary launch;
///  * **not listed, and the server has answered at least once** — the choice is CLEARED, so the next read falls back to the storefront the
///    server named as its default, and the market that went away is reported once so a screen can tell the customer;
///  * **the server has never answered** (a first launch, or an install that has never been online) — nothing happens, deliberately: an
///    empty list is not a statement that a market has closed, and clearing on it would throw away a choice because of a failed request.
///
/// It is inert while storefronts are off: nothing is read, nothing is cleared and nothing is reported.
class StaleStorefrontChoice {
  const StaleStorefrontChoice(
    this._preferences, {
    bool? enabled,
  }) : _enabled = enabled;

  final SharedPreferences _preferences;
  final bool? _enabled;

  bool get enabled => _enabled ?? StorefrontConfig.enabled;

  /// The market that was dropped, cleared from the device, or null when there was nothing to do.
  ///
  /// Call it after the server's answer has been stored — that is what makes the list current — and show
  /// [messageFor] when it answers a market.
  Future<StorefrontCountry?> forgetIfTheServerNoLongerListsIt() async {
    final StorefrontCountry? dropped = theDroppedChoice();

    if (dropped == null) {
      return null;
    }

    await _preferences.remove(AppConstants.storefrontCountry);

    return dropped;
  }

  /// The stored choice that is no longer served, without changing anything. Null while storefronts are off, when nothing is stored, when
  /// the server has never answered, and when the choice is still listed.
  StorefrontCountry? theDroppedChoice() {
    if (!enabled) {
      return null;
    }

    final Object? storedCode = _preferences.get(AppConstants.storefrontCountry);

    if (storedCode is! String || storedCode.trim().isEmpty) {
      return null;
    }

    final String code = storedCode.trim().toUpperCase();
    final List<StorefrontCountry> listed =
        StoredStorefronts(_preferences).read();

    if (listed.isEmpty) {
      return null;
    }

    if (listed.any((StorefrontCountry storefront) => storefront.code == code)) {
      return null;
    }

    return StorefrontCountry.all.firstWhere(
      (StorefrontCountry storefront) => storefront.code == code,
      orElse: () => StorefrontCountry.closed(code),
    );
  }

  /// The storefront the customer is moved to once the dropped one is forgotten: the one the server named its default, as
  /// `StorefrontConfig.resolve()` will answer on the next read.
  StorefrontCountry theStorefrontTheyMoveTo() =>
      StorefrontCountry.fallbackAmong(
        StoredStorefronts(_preferences).read(),
      );
}
