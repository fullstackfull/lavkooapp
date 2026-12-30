import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/local/session_secrets.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_decision.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/push_notification/storefront_topics.dart';

/// Puts this device on the topics [StorefrontTopics] says it belongs on, and TAKES IT OFF the ones it does not.
///
/// It is told three times: when the device token is registered (at login and at every start), when the customer moves to another
/// storefront, and when they sign out. The second and third are the ones that did not exist before — the app had no unsubscribe at all,
/// so a device that had once been on a market's audience stayed on it for ever.
///
/// While storefronts are off it only subscribes, to the one global topic, and leaves nothing: that is exactly what the app did before,
/// and a build that ships with the flag off must not start making calls it never made. Signing out of such a build unsubscribes nothing,
/// as before.
///
/// IT CARRIES TWO FAMILIES, and they are not governed by the same things. The marketing topics need the person's permission and are left
/// when they sign out. The market's MAINTENANCE topic needs no permission and survives signing out, because a customer who declined
/// marketing, or who has just signed out, still has to be told that the shop they are looking at is closed. The platform-wide
/// `maintenance_mode_start_user_app` is never left by any of this: the splash controller subscribes it at every start, as always, and the
/// backend still publishes platform-wide maintenance to it.
///
/// A topic call that fails is logged and the rest still run. The alternative is worse: a refused topic would otherwise fail the login
/// that registered the token, or stop the storefront switch half-done with the device on two markets' audiences at once. The next
/// [apply] puts it right, and [apply] runs at every start.
class StorefrontTopicSubscriber implements StorefrontChangeListener {
  StorefrontTopicSubscriber({
    required this.subscribeToTopic,
    required this.unsubscribeFromTopic,
    required this.currentStorefront,
    required this.availableStorefronts,
    required this.pushMarketingAllowed,
    this.isAnswerAsked = _neverAsked,
    bool? enabled,
  }) : _enabled = enabled;

  /// The one this app uses: Firebase for the topics, the saved choice for the storefront, the server's last list for the markets the shop
  /// has, and this device's own record for whether the person agreed to marketing on the push channel.
  ///
  /// `FirebaseMessaging.instance` is reached only when a call is actually made, so a test builds the subscriber with the main
  /// constructor and no Firebase app has to exist.
  factory StorefrontTopicSubscriber.forDevice(
    SharedPreferences preferences, {
    bool? enabled,
  }) {
    final StorefrontChoice choice =
        StorefrontChoice(preferences, enabled: enabled);
    final MarketingConsentStore consents = MarketingConsentStore(preferences);
    MarketingConsentDecision? answerFor(StorefrontCountry storefront) =>
        consents.decisionFor(
          market: storefront.code,
          channel: MarketingConsent.channelPush,
          purpose: MarketingConsent.purposeBroadcast,
        );

    return StorefrontTopicSubscriber(
      subscribeToTopic: (String topic) =>
          FirebaseMessaging.instance.subscribeToTopic(topic),
      unsubscribeFromTopic: (String topic) =>
          FirebaseMessaging.instance.unsubscribeFromTopic(topic),
      currentStorefront: choice.current,
      availableStorefronts: choice.available,
      pushMarketingAllowed: (StorefrontCountry storefront) =>
          _allows(preferences, answerFor(storefront)),
      isAnswerAsked: (StorefrontCountry storefront) =>
          PrivacyConsent(preferences).rule != null ||
          answerFor(storefront) != null,
      enabled: enabled,
    );
  }

  /// The newest answer decides. Where there is none, the country may let the shop write until a no. Whoever signed out took their yes with
  /// them: until somebody signs in or answers anew, the phone hears of no offers.
  static bool _allows(
      SharedPreferences preferences, MarketingConsentDecision? answer) {
    final DateTime? signedOutAt =
        DateTime.tryParse('${preferences.get(AppConstants.signedOutAt)}');
    if (signedOutAt != null &&
        !SessionSecrets.of(preferences).has(AppConstants.userLoginToken) &&
        !(answer?.answeredAt.isAfter(signedOutAt) ?? false)) {
      return false;
    }

    return answer?.isGranted ??
        PrivacyConsent(preferences).rule?.startsBeforeTheAnswer ??
        MarketingConsent.optIn;
  }

  static bool _neverAsked(StorefrontCountry storefront) => false;

  final Future<void> Function(String topic) subscribeToTopic;
  final Future<void> Function(String topic) unsubscribeFromTopic;

  final StorefrontCountry Function() currentStorefront;

  /// The storefronts the server last listed, so a market the shop opened after this app was built is one this device can also be taken
  /// off. Empty is fine: the six built-in ones are always covered.
  final List<StorefrontCountry> Function() availableStorefronts;

  /// Whether the person has agreed to marketing on the push channel for a storefront. While storefronts are off it is consulted only where
  /// [isAnswerAsked].
  final bool Function(StorefrontCountry storefront) pushMarketingAllowed;

  /// Whether the shop asks about push, or the person has answered: from then on the answer decides in a shop of one market too, and the
  /// global topic is left with a no. A shop that asks nobody goes on as it always did.
  final bool Function(StorefrontCountry storefront) isAnswerAsked;

  final bool? _enabled;

  /// Whether storefronts are on: the shop's own answer unless a test names one, so one run can test both.
  bool get enabled => _enabled ?? StorefrontConfig.enabled;

  /// The topics this device should be on now, for the storefront it is on: its marketing set and its operational set together.
  Set<String> get wanted => _wantedFor(currentStorefront());

  /// Both families for one storefront. They are asked separately because only the marketing half is governed by consent.
  Set<String> _wantedFor(StorefrontCountry storefront) => <String>{
        if (enabled ||
            !isAnswerAsked(storefront) ||
            pushMarketingAllowed(storefront))
          ...StorefrontTopics.forStorefront(
            storefront,
            enabled: enabled,
            marketingAllowed: pushMarketingAllowed(storefront),
          ),
        ...StorefrontTopics.operationalFor(storefront, enabled: enabled),
      };

  /// Subscribes what the current storefront wants and leaves everything else. Called when the device token is registered.
  Future<void> apply() => _settle(wanted);

  /// A customer who has moved to another storefront: the storefront they left is no longer wanted, so its topics are left and the new
  /// one's are joined. [StorefrontChangeNotifier] calls this only while storefronts are on.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) =>
      _settle(_wantedFor(change.current));

  /// A customer who has signed out: the device leaves every MARKETING topic, so it stops receiving the market's marketing once nobody is
  /// signed in on it. A shop of one market that asks nobody leaves nothing, as before.
  ///
  /// **The market's maintenance topic is kept**, which is why this settles on the operational set rather than on nothing. A signed-out
  /// customer still browses the shop, and a market closing for maintenance is not news that waits for a login: a device that left it at
  /// sign-out would show a working storefront that is shut. Marketing is the thing a signed-out device has no business receiving.
  Future<void> leaveEverything() =>
      _settle(StorefrontTopics.operationalFor(currentStorefront(), enabled: enabled));

  /// Leaves every topic this app could have put the device on except [target], and then joins [target].
  ///
  /// THE LEAVING COMES FIRST. A device that joined the new market before leaving the old one would be on both for a moment and could be
  /// handed one broadcast meant for the market it left, which is the very thing this feature exists to stop; leaving first can only cost
  /// a broadcast that was not seen. Missing one is better than one market's offer reaching another market's customer.
  ///
  /// With storefronts off nothing is unsubscribed while the shop asks nobody: the app made no such call before and must not start. Once it
  /// asks, only the global topic is left: the device was never on another.
  Future<void> _settle(Set<String> target) async {
    if (enabled) {
      final Set<String> toLeave =
          StorefrontTopics.everyTopicThisAppMaySubscribe(
        available: availableStorefronts(),
      )..removeAll(target);

      for (final String topic in toLeave) {
        await _call(unsubscribeFromTopic, topic, 'unsubscribe');
      }
    } else if (isAnswerAsked(currentStorefront()) &&
        !target.contains(AppConstants.topic)) {
      await _call(unsubscribeFromTopic, AppConstants.topic, 'unsubscribe');
    }

    for (final String topic in target) {
      await _call(subscribeToTopic, topic, 'subscribe');
    }
  }

  Future<void> _call(
    Future<void> Function(String topic) call,
    String topic,
    String what,
  ) async {
    try {
      await call(topic);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[push] $what $topic failed: ${error.runtimeType}');
      }
    }
  }
}
