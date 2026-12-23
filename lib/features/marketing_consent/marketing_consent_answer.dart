import 'dart:async';

import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/marketing/domain/models/marketing_consent_block.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_decision.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';

/// The one place an answer about marketing is written down on this device, and the one place the topics are re-applied after it.
///
/// A person answers on the per-channel sheet in the settings, or in the boxes the SERVER asks for on the account page and at every door
/// that makes an account (`MarketingConsentBoxes`, added once the backend published a route to send an answer to). All of them must write the same record, because the device's own store is what decides whether this device is on a market's marketing topic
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

    final bool thePushAnswerMoved = await _write(
        store: store,
        market: market,
        byChannel: byChannel,
        purpose: purpose,
        source: source);

    // Between the two on purpose: the screen can show the new answer the moment it is STORED, without waiting for Firebase to leave half
    // a dozen topics and join one. A switch that waited for all of that would sit under the finger showing the old answer.
    onRecorded?.call();

    if (thePushAnswerMoved) {
      await topics.apply();
    }
  }

  /// The answer the server has just stored with a new account, kept on this device as well.
  ///
  /// [sent] is what left the app: the server's own field names with `1` or `0`, and nothing at all when the shop asked nothing. It is
  /// filed for the storefront the account was made on. The topics are not waited for: the customer is on their way into the shop, and
  /// Firebase answering slowly about a topic is no reason to hold them at a form they have finished.
  static Future<void> recordTheAnswerOfANewAccount(
      Map<String, String> sent) async {
    final MarketingConsentBlock? asked =
        Provider.of<SplashController>(Get.context!, listen: false)
            .configModel
            ?.marketingConsent;
    if (asked == null || sent.isEmpty) {
      return;
    }

    final String market =
        Provider.of<StorefrontController>(Get.context!, listen: false)
            .current
            .code;

    final bool thePushAnswerMoved = await _write(
      store: MarketingConsentStore(await SharedPreferences.getInstance()),
      market: market,
      byChannel: <String, bool>{
        for (final String channel in asked.channels)
          if (sent.containsKey(asked.fields[channel]))
            channel: sent[asked.fields[channel]] == '1',
      },
      purpose: MarketingConsent.purposeBroadcast,
      source: MarketingConsent.sourceRegistration,
    );

    if (thePushAnswerMoved) {
      unawaited(di.sl<StorefrontTopicSubscriber>().apply());
    }
  }

  /// Writes one decision per channel, and says whether the one the topics depend on was among them.
  static Future<bool> _write({
    required MarketingConsentStore store,
    required String market,
    required Map<String, bool> byChannel,
    required String purpose,
    required String source,
  }) async {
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

    return thePushAnswerMoved;
  }
}
