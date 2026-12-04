import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/push_notification/storefront_topics.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// J-11 criterion 1: the marketing topics an install subscribes to are scoped by storefront, so one country's push cannot reach
/// another's audience. And, since 2026-12-04, the market's MAINTENANCE topic, which is the customer half of a pair whose server half the
/// backend had never built: `StorefrontLifecycle` told a paused market's SELLERS and told its CUSTOMERS nothing, so the shop a Kuwaiti
/// customer was looking at closed silently.
///
/// The two families are asserted separately because they are governed by different things -- marketing by the person's permission,
/// maintenance by nothing -- and the last group asserts the one rule they share: the case of the market suffix, which is the contract
/// with the backend and the thing this app got wrong once already.
///
/// [StorefrontTopics.forStorefront] takes the build flag as a parameter, so BOTH answers are measured in one run and the file does not
/// depend on how the build was made. What it does not cover is who calls it: that is storefront_topic_subscriber_test.dart.
void main() {
  // I1-04 / A1-17. The topic string is a CONTRACT with two other codebases, and the case is part of it: an FCM topic name is matched
  // against `[a-zA-Z0-9-_.~%]+`, which admits both cases, so a publisher and a subscriber that disagree on it send to a topic with no
  // listeners -- accepted, delivered nowhere, reported as sent. This group asserts the CONVENTION rather than a literal, so that the
  // pair cannot drift apart again by someone writing a new literal in the other case.
  group('the name is the convention the backend and the seller app also build', () {
    test('the suffix is the ISO code exactly as the code stands, which is upper case', () {
      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        expect(StorefrontTopics.of(storefront), '${AppConstants.topic}_${storefront.code}',
            reason: 'the suffix must be ${storefront.code}, not ${storefront.code.toLowerCase()}');
        expect(storefront.code, storefront.code.toUpperCase(), reason: 'a built-in code is upper case');
      }
    });

    test('a server answering in lower case still gives the upper-case topic, as the backend trims and upper-cases too', () {
      final StorefrontCountry? parsed = StorefrontCountry.tryParse(
          <String, Object?>{'country': ' kw ', 'currency': 'kwd'});

      expect(parsed?.code, 'KW');
      expect(StorefrontTopics.of(parsed!), 'sixvalley_KW');
    });

    test('and it is the whole set a lit build subscribes to, so the subscriber cannot use another spelling', () {
      expect(
        StorefrontTopics.forStorefront(StorefrontCountry.kuwait, enabled: true),
        <String>{'sixvalley_KW'},
      );
    });
  });

  group('with storefronts off, the set is the one global topic and nothing else', () {
    test('on Saudi Arabia, the storefront the app serves today', () {
      expect(
        StorefrontTopics.forStorefront(StorefrontCountry.saudiArabia,
            enabled: false),
        <String>{'sixvalley'},
      );
    });

    test('and the topic is the constant the app has always subscribed to', () {
      expect(AppConstants.topic, 'sixvalley');
      expect(
        StorefrontTopics.forStorefront(StorefrontCountry.saudiArabia,
            enabled: false),
        <String>{AppConstants.topic},
      );
    });

    test('on any other storefront, still only the global topic: a build with storefronts off has one market', () {
      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        expect(
          StorefrontTopics.forStorefront(storefront, enabled: false),
          <String>{AppConstants.topic},
          reason: storefront.code,
        );
      }
    });

    test('and consent is not consulted: a build with storefronts off never asked for one', () {
      expect(
        StorefrontTopics.forStorefront(StorefrontCountry.kuwait,
            enabled: false, marketingAllowed: false),
        <String>{AppConstants.topic},
      );
    });
  });

  group('with storefronts on, the set is the storefront\'s own topic', () {
    test('Kuwait hears Kuwait', () {
      expect(
        StorefrontTopics.forStorefront(StorefrontCountry.kuwait,
            enabled: true),
        <String>{'sixvalley_KW'},
      );
    });

    test('and the global topic is NOT in it: a global broadcast would reach every market', () {
      final Set<String> kuwait = StorefrontTopics.forStorefront(
          StorefrontCountry.kuwait,
          enabled: true);

      expect(kuwait, isNot(contains(AppConstants.topic)));
      expect(kuwait, hasLength(1));
    });

    test('no two storefronts share a topic, so one country\'s push cannot reach another\'s audience', () {
      final Set<String> topics = <String>{
        for (final StorefrontCountry storefront in StorefrontCountry.all)
          StorefrontTopics.of(storefront),
      };

      expect(topics, hasLength(StorefrontCountry.all.length));
      expect(
        topics,
        <String>{
          'sixvalley_SA',
          'sixvalley_AE',
          'sixvalley_KW',
          'sixvalley_QA',
          'sixvalley_BH',
          'sixvalley_OM',
        },
      );
    });

    test('SAUDI ARABIA DOES NOT KEEP THE BARE GLOBAL TOPIC, which is what makes the six markets disjoint', () {
      // The backend's naming item (I1-05) proposes that `sixvalley` stay as Saudi Arabia's topic. Every install that exists, in every
      // market, is already on `sixvalley`: were it read as Saudi Arabia's audience, Saudi marketing would reach all six markets at once.
      // This is the decision, pinned so that changing it is a visible change and not a drift.
      expect(StorefrontTopics.of(StorefrontCountry.saudiArabia),
          'sixvalley_SA');
      expect(StorefrontTopics.of(StorefrontCountry.saudiArabia),
          isNot(AppConstants.topic));
      expect(
        StorefrontTopics.forStorefront(StorefrontCountry.saudiArabia,
            enabled: true),
        isNot(contains(AppConstants.topic)),
      );
    });

    test('a storefront the server lists that this app does not know gets its own topic too', () {
      expect(
        StorefrontTopics.of(const StorefrontCountry(
            code: 'EG', path: '/eg', currency: 'EGP')),
        'sixvalley_EG',
      );
    });

    test('a person who has not agreed to marketing on this channel subscribes to nothing', () {
      expect(
        StorefrontTopics.forStorefront(StorefrontCountry.kuwait,
            enabled: true, marketingAllowed: false),
        isEmpty,
      );
    });
  });

  // A1-17, the customer half of the market maintenance pair. The backend builds this exact name in
  // `StorefrontPushTopics::customerMaintenance()`, through the same `ofMarket()` that serves the seller pair, and publishes to it from
  // `StorefrontLifecycle` on the edge a market enters or leaves maintenance.
  group('the market maintenance topic is the backend\'s name for it', () {
    test('it is the platform-wide customer maintenance topic with the market appended', () {
      expect(StorefrontTopics.maintenanceOf(StorefrontCountry.kuwait),
          'maintenance_mode_start_user_app_KW');
      expect(StorefrontTopics.maintenanceOf(StorefrontCountry.kuwait),
          '${AppConstants.maintenanceModeTopic}_KW');
    });

    test('and the platform-wide topic is the constant the splash controller has always subscribed to', () {
      expect(AppConstants.maintenanceModeTopic,
          'maintenance_mode_start_user_app');
    });

    test('the suffix is upper case, by the same rule as the marketing family', () {
      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        expect(StorefrontTopics.maintenanceOf(storefront),
            '${AppConstants.maintenanceModeTopic}_${storefront.code}',
            reason: storefront.code);
      }
    });

    test('a server answering in lower case still gives the upper-case topic', () {
      final StorefrontCountry? parsed = StorefrontCountry.tryParse(
          <String, Object?>{'country': ' kw ', 'currency': 'kwd'});

      expect(StorefrontTopics.maintenanceOf(parsed!),
          'maintenance_mode_start_user_app_KW');
    });

    test('no two markets share one, so one market\'s closure is not announced to another\'s customers', () {
      final Set<String> topics = <String>{
        for (final StorefrontCountry storefront in StorefrontCountry.all)
          StorefrontTopics.maintenanceOf(storefront),
      };

      expect(topics, hasLength(StorefrontCountry.all.length));
    });

    test('and it is never a marketing topic: the two families cannot collide', () {
      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        expect(StorefrontTopics.maintenanceOf(storefront),
            isNot(StorefrontTopics.of(storefront)),
            reason: storefront.code);
      }
    });
  });

  group('the operational set: what a device belongs on whatever it agreed to', () {
    test('with storefronts on it is this market\'s maintenance topic', () {
      expect(
        StorefrontTopics.operationalFor(StorefrontCountry.kuwait,
            enabled: true),
        <String>{'maintenance_mode_start_user_app_KW'},
      );
    });

    test('CONSENT DOES NOT GOVERN IT, and that is why it is not in the marketing set', () {
      // A person who declined marketing is still told the shop they are looking at is closed. The two answers are kept apart for exactly
      // this reason: `forStorefront` asks for a consent and `operationalFor` has nowhere to pass one.
      expect(
        StorefrontTopics.forStorefront(StorefrontCountry.kuwait,
            enabled: true, marketingAllowed: false),
        isEmpty,
      );
      expect(
        StorefrontTopics.operationalFor(StorefrontCountry.kuwait,
            enabled: true),
        isNotEmpty,
      );
    });

    test('with storefronts off it is EMPTY, which is not the same as no maintenance topic', () {
      // The platform-wide `maintenance_mode_start_user_app` is subscribed by the splash controller at every start and is not this set's
      // business. A build that ships with the flag off must make precisely the calls it made before.
      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        expect(StorefrontTopics.operationalFor(storefront, enabled: false),
            isEmpty,
            reason: storefront.code);
      }
    });
  });

  group('everything this app could have put the device on', () {
    test('holds the global topic, so an update that turns storefronts on can take the device off it', () {
      expect(
        StorefrontTopics.everyTopicThisAppMaySubscribe(),
        contains(AppConstants.topic),
      );
    });

    test('holds the demo topic as well, whatever string it carries', () {
      expect(
        StorefrontTopics.everyTopicThisAppMaySubscribe(),
        contains(AppConstants.demoTopic),
      );
    });

    test('holds every built-in storefront\'s topic', () {
      final Set<String> every =
          StorefrontTopics.everyTopicThisAppMaySubscribe();

      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        expect(every, contains(StorefrontTopics.of(storefront)),
            reason: storefront.code);
      }
    });

    test('holds a market the server has opened since this app was built', () {
      expect(
        StorefrontTopics.everyTopicThisAppMaySubscribe(
          available: <StorefrontCountry>[
            const StorefrontCountry(code: 'EG', path: '/eg', currency: 'EGP'),
          ],
        ),
        contains('sixvalley_EG'),
      );
    });

    test('holds every market\'s MAINTENANCE topic, so a customer who moves stops hearing the market they left', () {
      final Set<String> every =
          StorefrontTopics.everyTopicThisAppMaySubscribe();

      for (final StorefrontCountry storefront in StorefrontCountry.all) {
        expect(every, contains(StorefrontTopics.maintenanceOf(storefront)),
            reason: storefront.code);
      }
    });

    test('and the maintenance topic of a market the server has opened since this app was built', () {
      expect(
        StorefrontTopics.everyTopicThisAppMaySubscribe(
          available: <StorefrontCountry>[
            const StorefrontCountry(code: 'EG', path: '/eg', currency: 'EGP'),
          ],
        ),
        contains('maintenance_mode_start_user_app_EG'),
      );
    });

    test('BUT NOT THE PLATFORM-WIDE MAINTENANCE TOPIC, which this app must never leave', () {
      // This is the set the device is LEFT from. The backend does not replace `maintenance_mode_start_user_app`: it still carries what is
      // true of the whole platform, the splash controller subscribes it at every start, and a build older than the market topics has
      // nothing else. Putting it in this set would silence the one maintenance notice that has always worked.
      expect(StorefrontTopics.everyTopicThisAppMaySubscribe(),
          isNot(contains(AppConstants.maintenanceModeTopic)));
      expect(
        StorefrontTopics.everyTopicThisAppMaySubscribe(
          available: <StorefrontCountry>[
            const StorefrontCountry(code: 'EG', path: '/eg', currency: 'EGP'),
          ],
        ),
        isNot(contains(AppConstants.maintenanceModeTopic)),
      );
    });
  });
}
