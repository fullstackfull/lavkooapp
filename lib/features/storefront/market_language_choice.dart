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
///  * the market presents no list, or names no default, or the app is reading no language yet — **change nothing**, which is every market
///    while the platform's own list is what every market presents, and every build with storefronts off.
///
/// It only answers; moving the app's language is the caller's, so nothing here reaches into the localisation state.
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
