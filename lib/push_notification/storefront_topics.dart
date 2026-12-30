import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// WHICH MARKETING TOPICS THIS INSTALL SUBSCRIBES TO. One question, answered in one place, so the four controllers that subscribe a topic
/// cannot drift apart.
///
/// While storefronts are off the answer is exactly `{sixvalley}`: the one global topic the app has always subscribed to, which is the
/// topic the backend publishes every marketing broadcast to today. Nothing else is in the set, the per-market topics do not exist, and
/// consent is not consulted — the build behaves exactly as it always did.
///
/// While storefronts are on the answer is the current storefront's own topic, and the global one is NOT in it: a device on the Kuwaiti
/// storefront hears Kuwait's broadcasts and no other market's, which is the whole point. Marketing needs the person's permission for the
/// push channel, so a device whose owner has not agreed subscribes to nothing at all.
///
/// THE BACKEND MUST PUBLISH PER-MARKET BEFORE THE FLAG MAY BE TURNED ON. Its broadcast still goes to the one global topic (tracker
/// I1-05, not built), so an app with storefronts on would leave that topic and hear nothing. That is why
/// [StorefrontConfig.enabled] is off until the shop says otherwise and why both answers are tested.
///
/// THE MARKET MAINTENANCE TOPIC IS HERE TOO, AND IT IS NOT MARKETING. The backend began publishing a market's maintenance to its
/// customers on 2026-12-04 (`StorefrontLifecycle`, which until then told that market's SELLERS and told its customers nothing), so a
/// Kuwaiti customer's shop could close silently. That topic is OPERATIONAL, and three things follow from it:
///
///  - **consent does not govern it.** A person who declined marketing is still told the shop they are looking at is closed.
///  - **the platform-wide `maintenance_mode_start_user_app` is never left.** The backend does not replace it; it still carries what is
///    true of the whole platform, and the splash controller subscribes it at every start exactly as it always has. It is therefore NOT in
///    [everyTopicThisAppMaySubscribe], because that set is the one this app LEAVES from.
///  - **it survives signing out.** A signed-out customer still browses, and a closed market is not news that waits for a login.
///
/// The theme topic is still not here: a republished theme is a platform-wide fact and has no market in it.
class StorefrontTopics {
  const StorefrontTopics._();

  /// `sixvalley_KW`: the global topic's own name, then the storefront's ISO code, in the case the code is already in. The prefix is the
  /// existing topic rather than a new word, so a backend reading the app's topics sees the same family it already publishes to.
  ///
  /// THE CASE IS NOT A STYLE CHOICE, it is the contract, and this line was the one place in the platform that broke it. An FCM topic name
  /// is matched against `[a-zA-Z0-9-_.~%]+`, which admits both cases, so `sixvalley_KW` and `sixvalley_kw` are two different topics and
  /// nothing folds them together: a publisher and a subscriber that disagree send messages to a topic with no listeners, accepted by FCM
  /// and reported as sent. Every other builder on the platform appends the ISO code as it stands, which is upper case --
  /// `StorefrontPushTopics::ofMarket()` on the backend does `strtoupper(trim(...))` for all three of its families, and the seller app's
  /// `SellerPushTopics.maintenanceOf()` appends `MarketScope.countryCode`, which is `'SA'`. This app lower-cased it, and so subscribed to
  /// `sixvalley_kw` while the backend published to `sixvalley_KW`. Corrected here rather than on the backend because lower-casing there
  /// would have broken the seller-maintenance pair, which agrees today in upper case on both sides.
  ///
  /// `StorefrontCountry.code` is already trimmed and upper-cased by `tryParse`, whatever case the server answered in; the calls below
  /// state that contract rather than relying on it, exactly as the backend's own builder does.
  ///
  /// EVERY MARKET GETS A SUFFIX, SAUDI ARABIA INCLUDED, and that is a decision the backend has to agree to. The backend's own tracker
  /// item for the naming (I1-05, IN PROGRESS, nothing built) proposes instead that bare `sixvalley` stay as Saudi Arabia's topic. It
  /// cannot: every install that exists, in every market, is already subscribed to `sixvalley`, so the day the backend began treating that
  /// topic as Saudi Arabia's audience, Saudi marketing would go to every device in all six markets — the exact leak this feature exists
  /// to stop. Keeping `sixvalley` as the legacy global topic, which this app LEAVES when storefronts are on, and giving Saudi Arabia
  /// `sixvalley_SA` like everyone else, is what makes the markets disjoint.
  ///
  /// It is one line, in one place, so the other decision costs one line if the owner takes it.
  static String of(StorefrontCountry storefront) =>
      '${AppConstants.topic}_${_suffix(storefront)}';

  /// `maintenance_mode_start_user_app_KW`: the platform-wide customer maintenance topic, then the market, by the SAME rule as [of].
  ///
  /// The rule is shared deliberately. Two families built from two copies of the same rule is how this app came to subscribe to
  /// `sixvalley_kw` while the backend published to `sixvalley_KW` — one copy was changed and the other was not. There is one copy now, so
  /// a market's marketing topic and its maintenance topic cannot disagree about the case of the code, and if the owner ever takes the
  /// other naming decision it is still one line.
  ///
  /// The backend builds this exact name in `StorefrontPushTopics::customerMaintenance()`, upper case, through the same `ofMarket()` that
  /// serves the seller pair.
  static String maintenanceOf(StorefrontCountry storefront) =>
      '${AppConstants.maintenanceModeTopic}_${_suffix(storefront)}';

  /// The market suffix, in one place for every family: the ISO code as it stands, which is upper case.
  ///
  /// `StorefrontCountry.code` is already trimmed and upper-cased by `tryParse`, whatever case the server answered in; this states that
  /// contract rather than relying on it, exactly as the backend's own builder does.
  static String _suffix(StorefrontCountry storefront) =>
      storefront.code.trim().toUpperCase();

  /// The topics a device on [storefront] should be subscribed to, and the complete set: anything not in it is unsubscribed.
  ///
  /// [enabled] is whether storefronts are on, taken as a parameter so one run can test both answers. [marketingAllowed] is whether the
  /// person has agreed to marketing on the push channel for this market; it is not consulted while storefronts are off, because a build
  /// with them off has no consent screen and must keep the subscription it has always had.
  static Set<String> forStorefront(
    StorefrontCountry storefront, {
    bool? enabled,
    bool marketingAllowed = true,
  }) {
    if (!(enabled ?? StorefrontConfig.enabled)) {
      return <String>{AppConstants.topic};
    }

    return marketingAllowed ? <String>{of(storefront)} : const <String>{};
  }

  /// The OPERATIONAL topics a device on [storefront] belongs on: today, that market's maintenance topic and nothing else.
  ///
  /// Kept apart from [forStorefront] because the two answers are governed by different things. Marketing needs the person's permission and
  /// stops when they sign out; a market closing for maintenance is neither — a person who declined marketing still needs to be told the
  /// shop they are looking at is shut, and so does a person who has just signed out.
  ///
  /// While storefronts are off the answer is EMPTY, and that is not the same as "no maintenance topic": the platform-wide
  /// `maintenance_mode_start_user_app` is subscribed by the splash controller at every start, exactly as it always has been, and is not
  /// this set's business. A build that ships with the flag off therefore makes precisely the calls it made before.
  static Set<String> operationalFor(
    StorefrontCountry storefront, {
    bool? enabled,
  }) {
    return enabled ?? StorefrontConfig.enabled
        ? <String>{maintenanceOf(storefront)}
        : const <String>{};
  }

  /// Every PER-MARKET topic this app could have put this device on, so that what is no longer wanted can be left.
  ///
  /// It holds the global marketing topic as well as the per-market ones, which is what a device carries after an update that turns
  /// storefronts on: it was subscribed to `sixvalley` by the build before, and nothing but this list would ever take it off again. It also
  /// holds every market's MAINTENANCE topic, so a customer who moves from Kuwait to Qatar stops being told about Kuwait's maintenance —
  /// without that, a device would accumulate the maintenance notices of every market it had ever visited.
  ///
  /// **The platform-wide `maintenance_mode_start_user_app` is deliberately NOT here.** This is the set the device is LEFT from, and the
  /// backend does not replace that topic: it still carries what is true of the whole platform, and a build older than the market topics
  /// must not be cut off from it. Leaving it would silence the one maintenance notice that has always worked.
  ///
  /// [available] is the storefront list the server last answered with, so a market the shop has opened since this app was built is
  /// covered too. Its own six are always included.
  static Set<String> everyTopicThisAppMaySubscribe({
    List<StorefrontCountry> available = const <StorefrontCountry>[],
  }) {
    // Both global constants are listed although they hold the same string today, so a build that gave them different values would still
    // take the device off both. They are added rather than written as a set literal because the analyzer rejects a literal whose two
    // entries it can see are equal, and the point here is not to depend on their being equal.
    final Set<String> topics = <String>{}
      ..add(AppConstants.topic)
      ..add(AppConstants.demoTopic);

    for (final StorefrontCountry storefront in <StorefrontCountry>[
      ...StorefrontCountry.all,
      ...available,
    ]) {
      topics
        ..add(of(storefront))
        ..add(maintenanceOf(storefront));
    }

    return topics;
  }
}
