import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';

/// What language a customer reads in after they switch market (I1-16).
///
/// The server already answers each market's own languages, the one it writes in by default and the direction that one reads
/// (`App\Services\Storefront\MarketLanguage`, carried in the `/storefronts` answer). The app half was the missing one: a customer reading
/// Arabic who moved to a market that presents only English stayed on a language that market does not present, and a customer moving
/// between two Arabic markets could have been moved off the language they chose. This decides between those two, and decides nothing else:
///
///  * the language they are reading is one the new market presents — **keep it**, which is the common case and the one a customer notices
///    if it is got wrong;
///  * it is not — use **that market's own default**;
///  * the market presents no list — **change nothing**, which is every market while the platform's own list is what every market
///    presents, and every build with storefronts off;
///  * it presents a list but names no default it also presents — the **first language it listed**, which is the one it presents first.
///
/// A customer reading NOTHING is a fourth case, and it splits: a market that names a default it presents gives that default, and a market
/// that names none gives nothing -- the first-listed fallback is NOT applied, because it exists to get a customer off a language the
/// market does not present and a customer reading nothing is not on one. (This clause read "or the app is reading no language yet --
/// change nothing", which is only half of that; the code is right, the sentence was not, and both halves are now pinned in
/// `test/market_language_on_switch_test.dart`. Corrected 2026-12-04.) The app always has a locale, so nothing reaches this case today --
/// but a caller whose "what are they reading" seam defaulted to null would move every customer on every switch at a market that names a
/// default, which is why `StorefrontSwitcher` SKIPS the step rather than passing null.
///
/// It only answers; moving the app's language is the caller's, so nothing here reaches into the localisation state. The caller also owns
/// the one question only the build can answer: whether this build ships strings for the language the market asked for.
class MarketLanguageChoice {
  const MarketLanguageChoice();

  /// The language to read [market] in, or null when nothing should change.
  ///
  /// [reading] is the language the customer is on now (a locale code, as the app keeps it).
  String? languageFor({
    required StorefrontCountry market,
    required String? reading,
  }) {
    final String current = (reading ?? '').trim().toLowerCase();

    if (market.languages.isEmpty) {
      return null;
    }

    if (current.isNotEmpty && market.presents(current)) {
      return null;
    }

    final String? marketDefault = market.defaultLanguage?.trim().toLowerCase();

    if (marketDefault != null &&
        marketDefault.isNotEmpty &&
        market.presents(marketDefault)) {
      return marketDefault;
    }

    // A market that lists languages but names no usable default: the first it listed is the one it presents first, and leaving the
    // customer on a language the market does not present would be worse than moving them to one it does.
    return current.isEmpty || market.presents(current)
        ? null
        : market.languages.first;
  }
}
