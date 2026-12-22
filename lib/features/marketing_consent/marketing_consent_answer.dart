import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_decision.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';

/// The one place an answer about marketing is written down on this device, and the one place the topics are re-applied after it.
///
/// There are two screens where a person answers now: the per-channel sheet in the settings, and the boxes the SERVER asks for at
/// registration and on the account page (`MarketingConsentBoxes`, added once the backend published a route to send an answer to). Both
/// must write the same record, because the device's own store is what decides whether this device is on a market's marketing topic
/// (`StorefrontTopicSubscriber` reads `MarketingConsentStore.allows`). Two writers and one reader is how a person agrees to push on one
/// screen and stays off the topic anyway — which is precisely what happened while the account page wrote only to the server.
///
/// Append-only, like the backend's table: granting writes one decision, withdrawing writes another, and the answer in force is the newest
/// for that market, channel and purpose. Nothing is edited and nothing is deleted.
class MarketingConsentAnswer {
  const MarketingConsentAnswer._();

  /// Records one decision per channel in [byChannel] and then puts this device on, or off, the topics those answers imply.
  ///
  /// The topics are applied ONCE after every decision is recorded rather than per channel: `apply()` reads the whole store and asks
  /// Firebase to join one topic and leave the others, so calling it per channel would ask for the same work several times and leave the
  /// device briefly on a market it had just left.
  static Future<void> recordAll({
    required MarketingConsentStore store,
    required StorefrontTopicSubscriber topics,
    required String market,
    required Map<String, bool> byChannel,
    String purpose = MarketingConsent.purposeBroadcast,
    String source = MarketingConsent.sourceAccountPage,
    void Function()? onRecorded,
  }) async {
    if (byChannel.isEmpty) {
      return;
    }

    final DateTime answeredAt = DateTime.now().toUtc();
    bool thePushAnswerMoved = false;

    for (final MapEntry<String, bool> answer in byChannel.entries) {
      await store.record(MarketingConsentDecision(
        market: market,
        channel: answer.key,
        purpose: purpose,
        decision: answer.value
            ? MarketingConsent.decisionGranted
            : MarketingConsent.decisionWithdrawn,
        answeredAt: answeredAt,
        source: source,
      ));

      thePushAnswerMoved =
          thePushAnswerMoved || answer.key == MarketingConsent.channelPush;
    }

    // Between the two on purpose: the screen can show the new answer the moment it is STORED, without waiting for Firebase to leave half
    // a dozen topics and join one. A switch that waited for all of that would sit under the finger showing the old answer.
    onRecorded?.call();

    if (thePushAnswerMoved) {
      await topics.apply();
    }
  }
}
