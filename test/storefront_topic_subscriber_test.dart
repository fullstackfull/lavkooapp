import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_decision.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// J-11 criteria 1 and 2: the marketing topics are scoped by storefront, and a switch or a sign-out leaves the storefront the device is
/// no longer on while it joins the one it is.
///
/// SINCE 2026-12-04 IT SETTLES TWO FAMILIES, and the difference between them is most of what this file now measures. The marketing
/// topics need the person's permission and are left when they sign out. The market's maintenance topic -- the customer half of a pair the
/// backend had only ever told sellers about -- needs no permission and SURVIVES signing out, because a customer who declined marketing,
/// or who has just signed out, still has to be told that the shop they are looking at is closed.
///
/// Every call Firebase would be asked to make is recorded instead, so what is measured is the SET of topics joined and the SET left, not
/// a plugin. The build flag is a parameter of the subscriber, so both answers are measured in one run.
///
/// The test that protects every install that exists today is the first group: with storefronts off the subscription is exactly
/// `{sixvalley}` and NOT ONE unsubscribe call is made, because the app made none before and the backend still publishes every marketing
/// broadcast to that topic (tracker I1-05 is not built).
void main() {
  late List<String> joined;
  late List<String> left;

  setUp(() {
    joined = <String>[];
    left = <String>[];
  });

  StorefrontTopicSubscriber subscriberOn(
    StorefrontCountry storefront, {
    required bool enabled,
    bool marketingAllowed = true,
    List<StorefrontCountry> available = const <StorefrontCountry>[],
  }) =>
      StorefrontTopicSubscriber(
        subscribeToTopic: (String topic) async => joined.add(topic),
        unsubscribeFromTopic: (String topic) async => left.add(topic),
        currentStorefront: () => storefront,
        availableStorefronts: () => available,
        pushMarketingAllowed: (_) => marketingAllowed,
        enabled: enabled,
      );

  StorefrontChange moveFrom(
          StorefrontCountry previous, StorefrontCountry current) =>
      StorefrontChange(previous: previous, current: current, signedIn: true);

  /// What a lit build joins for one market: its marketing topic and its maintenance topic, in the order the subscriber settles them.
  List<String> bothFamiliesOf(String code) => <String>[
        'sixvalley_$code',
        '${AppConstants.maintenanceModeTopic}_$code',
      ];

  group('with storefronts off: exactly what the app did before', () {
    test('the device token registration subscribes sixvalley and nothing else', () async {
      await subscriberOn(StorefrontCountry.saudiArabia, enabled: false).apply();

      expect(joined, <String>[AppConstants.topic]);
      expect(joined, <String>['sixvalley']);
    });

    test('and unsubscribes from nothing at all', () async {
      await subscriberOn(StorefrontCountry.saudiArabia, enabled: false).apply();

      expect(left, isEmpty);
    });

    test('signing out leaves nothing, as before', () async {
      await subscriberOn(StorefrontCountry.saudiArabia, enabled: false)
          .leaveEverything();

      expect(left, isEmpty);
      expect(joined, isEmpty);
    });

    test('a storefront change tells it nothing new: the set is the global topic whatever market is named', () async {
      await subscriberOn(StorefrontCountry.kuwait, enabled: false)
          .onStorefrontChanged(
              moveFrom(StorefrontCountry.saudiArabia, StorefrontCountry.kuwait));

      expect(joined, <String>[AppConstants.topic]);
      expect(left, isEmpty);
    });

    test('and a person who has refused marketing is still on the global topic, because this build never asked them', () async {
      await subscriberOn(StorefrontCountry.saudiArabia,
              enabled: false, marketingAllowed: false)
          .apply();

      expect(joined, <String>[AppConstants.topic]);
      expect(left, isEmpty);
    });
  });

  group('with storefronts on', () {
    test('the device joins the current storefront\'s marketing topic and its maintenance topic', () async {
      await subscriberOn(StorefrontCountry.kuwait, enabled: true).apply();

      expect(joined, bothFamiliesOf('KW'));
    });

    test('and leaves the global topic, which is where it was before the update', () async {
      await subscriberOn(StorefrontCountry.kuwait, enabled: true).apply();

      expect(left, contains(AppConstants.topic));
    });

    test('and leaves every other market\'s topic', () async {
      await subscriberOn(StorefrontCountry.kuwait, enabled: true).apply();

      expect(left, contains('sixvalley_SA'));
      expect(left, contains('sixvalley_AE'));
      expect(left, contains('sixvalley_QA'));
      expect(left, contains('sixvalley_BH'));
      expect(left, contains('sixvalley_OM'));
      expect(left, isNot(contains('sixvalley_KW')));
    });

    test('and every other market\'s MAINTENANCE topic, so a device does not accumulate the closures of every market it has visited', () async {
      await subscriberOn(StorefrontCountry.kuwait, enabled: true).apply();

      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        final String topic =
            '${AppConstants.maintenanceModeTopic}_${storefront.code}';

        if (storefront.code == 'KW') {
          expect(left, isNot(contains(topic)));
          continue;
        }

        expect(left, contains(topic), reason: storefront.code);
      }
    });

    test('and NEVER the platform-wide maintenance topic, whatever it is told to do', () async {
      // The one maintenance notice that has always worked: the splash controller subscribes it at every start, the backend still
      // publishes platform-wide maintenance to it, and a build older than the market topics has nothing else. Leaving it would silence
      // the lot. Asserted across all three entry points, because each settles its own set.
      final StorefrontTopicSubscriber subscriber =
          subscriberOn(StorefrontCountry.kuwait, enabled: true);

      await subscriber.apply();
      await subscriber.leaveEverything();
      await subscriber.onStorefrontChanged(
          moveFrom(StorefrontCountry.kuwait, StorefrontCountry.qatar));

      expect(left, isNot(contains(AppConstants.maintenanceModeTopic)));
      expect(left, isNotEmpty);
    });

    test('a switch leaves the storefront the customer left and joins the one they chose', () async {
      await subscriberOn(StorefrontCountry.kuwait, enabled: true)
          .onStorefrontChanged(
              moveFrom(StorefrontCountry.saudiArabia, StorefrontCountry.kuwait));

      expect(joined, bothFamiliesOf('KW'));
      expect(left, contains('sixvalley_SA'));
      expect(left, contains('${AppConstants.maintenanceModeTopic}_SA'));
      expect(left, isNot(contains('sixvalley_KW')));
    });

    test('the switch is judged by the storefront the change names, not by the one the subscriber would resolve', () async {
      // The subscriber is told it is on Saudi Arabia, and the change says the customer has moved to Qatar. What the change says wins:
      // the notifier runs after the headers are rebuilt, and it is the authority on where the customer now is.
      await subscriberOn(StorefrontCountry.saudiArabia, enabled: true)
          .onStorefrontChanged(
              moveFrom(StorefrontCountry.kuwait, StorefrontCountry.qatar));

      expect(joined, bothFamiliesOf('QA'));
      expect(left, contains('sixvalley_KW'));
      expect(left, contains('sixvalley_SA'));
      expect(left, contains('${AppConstants.maintenanceModeTopic}_KW'));
    });

    test('a market the server has opened since this app was built is left as well', () async {
      await subscriberOn(
        StorefrontCountry.kuwait,
        enabled: true,
        available: <StorefrontCountry>[
          const StorefrontCountry(code: 'EG', path: '/eg', currency: 'EGP'),
        ],
      ).apply();

      expect(left, contains('sixvalley_EG'));
    });

    test('signing out leaves every MARKETING topic, this market\'s included', () async {
      await subscriberOn(StorefrontCountry.kuwait, enabled: true)
          .leaveEverything();

      expect(left, contains('sixvalley_KW'));
      expect(left, contains(AppConstants.topic));
      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        expect(left, contains('sixvalley_${storefront.code}'),
            reason: storefront.code);
      }
    });

    test('BUT KEEPS THIS MARKET\'S MAINTENANCE TOPIC: a closed shop is not news that waits for a login', () async {
      // A signed-out customer still browses. A device that left this topic at sign-out would show them a working storefront that is shut,
      // which is the defect this pair was built to close -- only moved from "nobody is told" to "nobody signed out is told".
      await subscriberOn(StorefrontCountry.kuwait, enabled: true)
          .leaveEverything();

      expect(joined, <String>['${AppConstants.maintenanceModeTopic}_KW']);
      expect(left,
          isNot(contains('${AppConstants.maintenanceModeTopic}_KW')));
    });

    test('and signing out still leaves the maintenance topic of every OTHER market', () async {
      await subscriberOn(StorefrontCountry.kuwait, enabled: true)
          .leaveEverything();

      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        if (storefront.code == 'KW') {
          continue;
        }

        expect(left,
            contains('${AppConstants.maintenanceModeTopic}_${storefront.code}'),
            reason: storefront.code);
      }
    });

    test('a person who has not agreed joins no MARKETING topic, and is still told when their market closes', () async {
      // Consent governs marketing and nothing else. Refusing a shop's offers is not refusing to be told the shop is shut.
      await subscriberOn(StorefrontCountry.kuwait,
              enabled: true, marketingAllowed: false)
          .apply();

      expect(joined, <String>['${AppConstants.maintenanceModeTopic}_KW']);
      expect(left, contains('sixvalley_KW'));
      expect(left, contains(AppConstants.topic));
    });

    test('THE LEAVING COMES BEFORE THE JOINING, so a device is never on two markets at once', () async {
      // Recorded in one list, in the order the calls were made, so the order itself is what is asserted. A device that joined the new
      // market first would be on both for a moment and could be handed a broadcast meant for the market it left.
      final List<String> calls = <String>[];
      final StorefrontTopicSubscriber subscriber = StorefrontTopicSubscriber(
        subscribeToTopic: (String topic) async => calls.add('join $topic'),
        unsubscribeFromTopic: (String topic) async => calls.add('leave $topic'),
        currentStorefront: () => StorefrontCountry.kuwait,
        availableStorefronts: () => const <StorefrontCountry>[],
        pushMarketingAllowed: (_) => true,
        enabled: true,
      );

      await subscriber.onStorefrontChanged(
          moveFrom(StorefrontCountry.saudiArabia, StorefrontCountry.kuwait));

      // Asserted as "every leave precedes every join" rather than against one index, so neither family can slip in front of the leaving
      // as the sets grow.
      final int lastLeave =
          calls.lastIndexWhere((String call) => call.startsWith('leave '));
      final int firstJoin =
          calls.indexWhere((String call) => call.startsWith('join '));

      expect(lastLeave, lessThan(firstJoin), reason: calls.join(', '));
      expect(
        calls.where((String call) => call.startsWith('join ')).toList(),
        <String>[
          'join sixvalley_KW',
          'join ${AppConstants.maintenanceModeTopic}_KW',
        ],
      );
      expect(calls, contains('leave sixvalley_SA'));
      expect(calls, contains('leave ${AppConstants.topic}'));
      expect(calls,
          contains('leave ${AppConstants.maintenanceModeTopic}_SA'));
    });

    test('a topic call that fails does not stop the rest', () async {
      final StorefrontTopicSubscriber subscriber = StorefrontTopicSubscriber(
        subscribeToTopic: (String topic) async =>
            throw StateError('no network'),
        unsubscribeFromTopic: (String topic) async => left.add(topic),
        currentStorefront: () => StorefrontCountry.kuwait,
        availableStorefronts: () => const <StorefrontCountry>[],
        pushMarketingAllowed: (_) => true,
        enabled: true,
      );

      await subscriber.apply();

      expect(left, contains(AppConstants.topic));
    });
  });

  group('the one place the question is answered', () {
    test('the subscriber\'s wanted set is what StorefrontTopics says, and nothing is decided twice', () async {
      final StorefrontTopicSubscriber off =
          subscriberOn(StorefrontCountry.kuwait, enabled: false);
      final StorefrontTopicSubscriber on =
          subscriberOn(StorefrontCountry.kuwait, enabled: true);

      expect(off.wanted, <String>{AppConstants.topic});
      expect(on.wanted, <String>{
        'sixvalley_KW',
        '${AppConstants.maintenanceModeTopic}_KW',
      });
    });
  });
  /// THE OBJECT THE APP ITSELF BUILDS, not one a test wired by hand.
  ///
  /// Every other group here passes `enabled` in and supplies its own closures, so it measures the CLASS. What the four production call
  /// sites use is [StorefrontTopicSubscriber.forDevice], and nothing measured that: its `enabled` default, the storefront it reads and
  /// the consent it asks for are wiring, and wiring that no test runs is wiring that can be wrong. Three mutations of it survived the
  /// whole suite — the worst of them turning per-market topics on in a build that ships with them off, which would take every install
  /// that exists off `sixvalley` and stop every marketing push, because the backend publishes to nothing else (tracker I1-05).
  ///
  /// [StorefrontTopicSubscriber.wanted] asks the whole chain — the build flag, the saved storefront, the consent store — and touches
  /// Firebase not at all, so the real object can be measured without a Firebase app. The expectations are written as a function of
  /// [StorefrontConfig.enabled], so the SAME assertions run in both of CI's builds and each one pins its own answer.
  group('the subscriber the app builds for this device', () {
    late SharedPreferences preferences;

    /// A device that chose Kuwait, with the shop listing Saudi Arabia and Kuwait.
    Future<void> deviceOnKuwait({
      List<MarketingConsentDecision> answered =
          const <MarketingConsentDecision>[],
    }) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppConstants.storefrontCountry: 'KW',
      });
      preferences = await SharedPreferences.getInstance();
      await StoredStorefronts(preferences).save(const <StorefrontCountry>[
        StorefrontCountry.saudiArabia,
        StorefrontCountry(
            code: 'KW', path: '/kw', currency: 'KWD', sellable: true),
      ]);

      final MarketingConsentStore consents =
          MarketingConsentStore(preferences);
      for (final MarketingConsentDecision decision in answered) {
        await consents.record(decision);
      }
    }

    MarketingConsentDecision grant(String channel) => MarketingConsentDecision(
          market: 'KW',
          channel: channel,
          purpose: MarketingConsent.purposeBroadcast,
          decision: MarketingConsent.decisionGranted,
          answeredAt: DateTime.utc(2026, 11, 22),
        );

    test('takes its enabled from the build flag: the global topic alone in a build with storefronts off, this market\'s own in one with them on',
        () async {
      await deviceOnKuwait(
          answered: <MarketingConsentDecision>[
            grant(MarketingConsent.channelPush)
          ]);

      expect(
        StorefrontTopicSubscriber.forDevice(preferences).wanted,
        StorefrontConfig.enabled
            ? <String>{
                'sixvalley_KW',
                '${AppConstants.maintenanceModeTopic}_KW',
              }
            : <String>{AppConstants.topic},
        reason:
            'a forDevice that did not follow the build flag would, in the build that ships, take every install off the one topic the backend publishes to',
      );
    });

    test('reads the storefront the customer chose only in a build with storefronts on', () async {
      await deviceOnKuwait();

      expect(
        StorefrontTopicSubscriber.forDevice(preferences)
            .currentStorefront()
            .code,
        StorefrontConfig.enabled
            ? 'KW'
            : StorefrontCountry.defaultCountry.code,
      );
    });

    test('asks the PUSH consent of this market, and no other channel\'s', () async {
      await deviceOnKuwait(
          answered: <MarketingConsentDecision>[
            grant(MarketingConsent.channelEmail)
          ]);

      expect(
        StorefrontTopicSubscriber.forDevice(preferences)
            .pushMarketingAllowed(StorefrontCountry.kuwait),
        isFalse,
        reason:
            'an e-mail answer is not a push answer: a forDevice reading the wrong channel would put the device on a marketing topic nobody agreed to',
      );

      await deviceOnKuwait(
          answered: <MarketingConsentDecision>[
            grant(MarketingConsent.channelPush)
          ]);

      expect(
        StorefrontTopicSubscriber.forDevice(preferences)
            .pushMarketingAllowed(StorefrontCountry.kuwait),
        isTrue,
      );
    });

    test('a person who has answered nothing is on no marketing topic in a build with storefronts on, only this market\'s maintenance topic, and on the global one in a build with them off',
        () async {
      await deviceOnKuwait();

      expect(
        StorefrontTopicSubscriber.forDevice(preferences).wanted,
        StorefrontConfig.enabled
            ? <String>{'${AppConstants.maintenanceModeTopic}_KW'}
            : <String>{AppConstants.topic},
        reason:
            'an unanswered consent means no marketing, not silence about the market closing',
      );
    });

    test('knows the markets the shop listed, so a device can be taken off one the app was not built with', () async {
      await deviceOnKuwait();

      expect(
        StorefrontTopicSubscriber.forDevice(preferences)
            .availableStorefronts()
            .map((StorefrontCountry storefront) => storefront.code),
        StorefrontConfig.enabled
            ? <String>['SA', 'KW']
            : const <String>[],
      );
    });
  });
}

