import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_answer.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// One writer for one reader: the answer the ACCOUNT PAGE saves is the answer the device acts on (A2-13, I1-08).
///
/// This app has had a per-channel consent sheet, an append-only device store and a topic subscriber that reads it for several rounds, and
/// the sheet's own docblock said what was missing: "those senders live on the server, which publishes no route for a customer to record a
/// decision through ... that is one named endpoint missing, not a second scheme". The endpoint exists now, and the boxes the server asks
/// for were wired to it -- and ONLY to it, which made the app hold two consent paths with one reader between them. A person who agreed to
/// push on the account page was recorded on the server and stayed off this market's marketing topic, because the device's own store still
/// read "nothing answered".
///
/// `MarketingConsentAnswer` is the one writer both screens use. These cases drive it directly, because what matters is the store and the
/// topics afterwards and not which screen called it.
void main() {
  const List<StorefrontCountry> listed = <StorefrontCountry>[
    StorefrontCountry.saudiArabia,
    StorefrontCountry(code: 'KW', path: '/kw', currency: 'KWD', sellable: true),
  ];

  late SharedPreferences preferences;
  late MarketingConsentStore store;
  late List<String> joined;
  late List<String> left;

  /// The same shape the sheet's own suite builds, so what is driven here is the subscriber the app uses and not a stand-in for it.
  StorefrontTopicSubscriber subscriber() {
    final StorefrontChoice choice =
        StorefrontChoice(preferences, enabled: true);

    return StorefrontTopicSubscriber(
      subscribeToTopic: (String topic) async => joined.add(topic),
      unsubscribeFromTopic: (String topic) async => left.add(topic),
      currentStorefront: choice.current,
      availableStorefronts: choice.available,
      pushMarketingAllowed: (StorefrontCountry storefront) => store.allows(
        market: storefront.code,
        channel: MarketingConsent.channelPush,
        purpose: MarketingConsent.purposeBroadcast,
      ),
      enabled: true,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.storefrontCountry: 'KW',
    });
    preferences = await SharedPreferences.getInstance();
    await StoredStorefronts(preferences).save(listed);
    store = MarketingConsentStore(preferences);
    joined = <String>[];
    left = <String>[];
  });

  test('a grant on the account page is recorded on this device, per channel',
      () async {
    await MarketingConsentAnswer.recordAll(
      store: store,
      topics: subscriber(),
      market: 'KW',
      byChannel: const <String, bool>{
        'email': true,
        'push': true,
        'sms': false
      },
    );

    expect(
        store.allows(
            market: 'KW',
            channel: 'email',
            purpose: MarketingConsent.purposeBroadcast),
        isTrue);
    expect(
        store.allows(
            market: 'KW',
            channel: 'push',
            purpose: MarketingConsent.purposeBroadcast),
        isTrue);
    expect(
        store.allows(
            market: 'KW',
            channel: 'sms',
            purpose: MarketingConsent.purposeBroadcast),
        isFalse);
  });

  test(
      'and the push grant puts this device on that market\'s topic, which is the whole point',
      () async {
    await MarketingConsentAnswer.recordAll(
      store: store,
      topics: subscriber(),
      market: 'KW',
      byChannel: const <String, bool>{'push': true},
    );

    expect(joined, contains('sixvalley_KW'));
  });

  test('withdrawing on the account page takes the device off it again',
      () async {
    await MarketingConsentAnswer.recordAll(
        store: store,
        topics: subscriber(),
        market: 'KW',
        byChannel: const <String, bool>{'push': true});
    joined = <String>[];
    left = <String>[];

    await MarketingConsentAnswer.recordAll(
        store: store,
        topics: subscriber(),
        market: 'KW',
        byChannel: const <String, bool>{'push': false});

    expect(left, contains('sixvalley_KW'));
    expect(joined, isNot(contains('sixvalley_KW')));
  });

  test(
      'an answer about e-mail alone asks the topics nothing, because the device subscription does not carry that channel',
      () async {
    await MarketingConsentAnswer.recordAll(
        store: store,
        topics: subscriber(),
        market: 'KW',
        byChannel: const <String, bool>{'email': true});

    expect(joined, isEmpty);
    expect(left, isEmpty);
  });

  test(
      'nothing at all is written for an empty answer, so a save that changed nothing records nothing',
      () async {
    await MarketingConsentAnswer.recordAll(
        store: store,
        topics: subscriber(),
        market: 'KW',
        byChannel: const <String, bool>{});

    expect(store.history(), isEmpty);
    expect(joined, isEmpty);
  });

  test(
      'changing one\'s mind keeps the first decision: the store is append-only, like the backend\'s table',
      () async {
    await MarketingConsentAnswer.recordAll(
        store: store,
        topics: subscriber(),
        market: 'KW',
        byChannel: const <String, bool>{'email': true});
    await MarketingConsentAnswer.recordAll(
        store: store,
        topics: subscriber(),
        market: 'KW',
        byChannel: const <String, bool>{'email': false});

    expect(store.history().length, 2);
    expect(
        store.allows(
            market: 'KW',
            channel: 'email',
            purpose: MarketingConsent.purposeBroadcast),
        isFalse);
  });

  test('an answer is for the market it was given in and reaches no other',
      () async {
    await MarketingConsentAnswer.recordAll(
        store: store,
        topics: subscriber(),
        market: 'KW',
        byChannel: const <String, bool>{'push': true});

    expect(
        store.allows(
            market: 'SA',
            channel: 'push',
            purpose: MarketingConsent.purposeBroadcast),
        isFalse);
  });

  test(
      'the answer is filed as the account page, which is a source the backend already knows',
      () async {
    await MarketingConsentAnswer.recordAll(
        store: store,
        topics: subscriber(),
        market: 'KW',
        byChannel: const <String, bool>{'push': true});

    expect(store.history().single.source, MarketingConsent.sourceAccountPage);
  });

  test(
      'the screen is told once the answer is stored and before the topics are asked about',
      () async {
    final List<int> topicsWhenTheScreenWasTold = <int>[];

    await MarketingConsentAnswer.recordAll(
      store: store,
      topics: subscriber(),
      market: 'KW',
      byChannel: const <String, bool>{'push': true},
      onRecorded: () => topicsWhenTheScreenWasTold.add(joined.length),
    );

    expect(topicsWhenTheScreenWasTold, <int>[0],
        reason:
            'a switch that waited for Firebase would show the old answer under the finger');
    expect(joined, isNotEmpty);
  });
}
