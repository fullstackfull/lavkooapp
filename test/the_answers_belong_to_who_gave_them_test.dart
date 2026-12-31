import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/marketing/domain/models/marketing_consent_block.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/features/privacy/widgets/privacy_asks_once.dart';
import 'package:syriapharmacy/features/privacy/widgets/privacy_settings_entries.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';
import 'the_apps_letters.dart';
import 'the_whole_app.dart';

/// Two customers and one phone. What the first answered about being measured and about offers is theirs: the second is asked, and nothing
/// of the first one's yes goes out in the second one's name.
void main() {
  setUpAll(readTheAppsLetters);

  late TheWholeApp app;
  late List<String> topics;
  late int customer;

  const Map<String, Object> asksFirst = <String, Object>{
    'ask': true,
    'starts_before_the_answer': false,
  };

  Finder button(String key) => find.byKey(ValueKey<String>(key));
  final Finder measuring = find.text(words('en', 'privacy_measuring_title'));
  final Finder offers = find.text(words('en', 'privacy_push_title'));

  Future<void> open(WidgetTester tester,
      {Map<String, Object> rule = asksFirst,
      Widget page =
          const PrivacyAsksOnce(child: Scaffold(body: Text('shop')))}) async {
    PrivacyAsksOnce.asked.clear();
    customer = 1;
    topics = <String>[];
    app = await TheWholeApp.of(tester,
        settings: <String, Object>{AppConstants.privacyRule: jsonEncode(rule)},
        config: shopConfig()
          ..marketingConsent = const MarketingConsentBlock(
              purpose: 'broadcast',
              channels: <String>['push'],
              fields: <String, String>{'push': 'marketing_consent_push'}));
    app.shop.answers.addAll({
      AppConstants.loginUri: (_) => <String, Object>{
            'token': 'pass of $customer',
            'message': 'welcome',
          },
      AppConstants.customerUri: (_) => <String, Object>{'id': customer},
    });
    final StorefrontTopicSubscriber forDevice =
        StorefrontTopicSubscriber.forDevice(app.settings, enabled: false);
    di.sl.unregister<StorefrontTopicSubscriber>();
    di.sl
        .registerSingleton<StorefrontTopicSubscriber>(StorefrontTopicSubscriber(
      subscribeToTopic: (String topic) async => topics.add('+$topic'),
      unsubscribeFromTopic: (String topic) async => topics.add('-$topic'),
      currentStorefront: forDevice.currentStorefront,
      availableStorefronts: () => const <StorefrontCountry>[],
      pushMarketingAllowed: forDevice.pushMarketingAllowed,
      isAnswerAsked: forDevice.isAnswerAsked,
      enabled: false,
    ));
    await ScreenHarness.open(tester, screen: page, providers: app.providers);
    await TheWholeApp.letItRun(tester);
  }

  Future<void> signIn(WidgetTester tester, int who) async {
    customer = who;
    await tester.runAsync(() => app
        .held<AuthController>()
        .login('somebody', 'secret', 'email', FromPage.login));
    await TheWholeApp.letItRun(tester);
  }

  Future<void> signOut(WidgetTester tester) async {
    await tester.runAsync(app.held<AuthController>().clearSharedData);
    app.held<ProfileController>().clearProfileData();
    await TheWholeApp.letItRun(tester);
  }

  Future<void> sayYesToBoth(WidgetTester tester) async {
    expect(measuring, findsOneWidget);
    await tester.tap(button('privacy_yes'));
    await TheWholeApp.letItRun(tester);
    expect(offers, findsOneWidget);
    await tester.tap(button('privacy_yes'));
    await TheWholeApp.letItRun(tester);
    expect(button('privacy_yes'), findsNothing);
  }

  /// What the requests said that carried the pass of [who].
  Set<Object?> saidFor(int who) => <Object?>{
        for (final RequestOptions one in app.shop.asked)
          if (one.headers['Authorization'] == 'Bearer pass of $who')
            one.headers['X-Privacy-Consent'],
      };

  testWidgets('the next customer is asked, and no yes goes out for them',
      (tester) async {
    await open(tester);
    await sayYesToBoth(tester);
    await signIn(tester, 1);
    await tester.runAsync(app.held<ProfileController>().getUserInfo);
    expect(button('privacy_yes'), findsNothing, reason: 'they have answered');
    expect(topics, <String>['+${AppConstants.topic}']);

    await signOut(tester);
    topics.clear();
    await signIn(tester, 2);

    expect(measuring, findsOneWidget, reason: 'nobody has asked the second');
    expect(saidFor(2), <Object?>{null});
    expect(topics, <String>['-${AppConstants.topic}']);
    expect(PrivacyConsent(app.settings).mayMeasure, isFalse);

    await tester.tap(button('privacy_no'));
    await TheWholeApp.letItRun(tester);
    await tester.tap(button('privacy_no'));
    await TheWholeApp.letItRun(tester);
    expect(PrivacyConsent(app.settings).answer, isFalse);
  });

  testWidgets('the same customer is not asked again, and their yes stands',
      (tester) async {
    await open(tester);
    await sayYesToBoth(tester);
    await signIn(tester, 1);
    await tester.runAsync(app.held<ProfileController>().getUserInfo);
    await signOut(tester);
    topics.clear();
    await signIn(tester, 1);

    expect(button('privacy_yes'), findsNothing);
    expect(topics, <String>['+${AppConstants.topic}']);
    expect(PrivacyConsent(app.settings).answer, isTrue);
  });

  testWidgets('whoever goes on after the sign-out is measured by no older yes',
      (tester) async {
    await open(tester);
    await sayYesToBoth(tester);
    await signIn(tester, 1);
    await tester.runAsync(app.held<ProfileController>().getUserInfo);
    expect(PrivacyConsent(app.settings).answer, isTrue);
    app.shop.asked.clear();

    await signOut(tester);
    await tester.runAsync(() =>
        app.held<ProductController>().getLatestProductList(1, isUpdate: false));
    await TheWholeApp.letItRun(tester);
    expect(PrivacyConsent(app.settings).mayMeasure, isFalse);
    expect(PrivacyConsent(app.settings).isToBeAsked, isTrue);
    expect(app.shop.asked, isNotEmpty);
    expect(<Object?>{
      for (final RequestOptions one in app.shop.asked)
        one.headers['X-Privacy-Consent']
    }, <Object?>{
      null
    });
  });

  testWidgets('a no goes on after the sign-out', (tester) async {
    await open(tester, rule: const <String, Object>{
      'ask': true,
      'starts_before_the_answer': true,
    });
    await signIn(tester, 1);
    await tester.tap(button('privacy_no'));
    await TheWholeApp.letItRun(tester);
    await tester.tap(button('privacy_no'));
    await TheWholeApp.letItRun(tester);
    await signOut(tester);
    expect(PrivacyConsent(app.settings).mayMeasure, isFalse);
    expect(PrivacyConsent(app.settings).isToBeAsked, isFalse);
  });

  testWidgets('the yes of somebody the shop never named is nobody else\'s',
      (tester) async {
    await open(tester);
    final Object? Function(RequestOptions)? names =
        app.shop.answers[AppConstants.customerUri];
    app.shop.answers[AppConstants.customerUri] =
        (_) => ResponseBody.fromString('{}', 500);
    await signIn(tester, 1);
    await sayYesToBoth(tester);
    await signOut(tester);
    topics.clear();

    app.shop.answers[AppConstants.customerUri] = names!;
    await signIn(tester, 2);
    expect(measuring, findsOneWidget, reason: 'nobody has asked the second');
    expect(saidFor(2), <Object?>{null});
    expect(PrivacyConsent(app.settings).mayMeasure, isFalse);
    expect(topics, isNot(contains('+${AppConstants.topic}')));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('until it is known who it is, an older yes does not count',
      (tester) async {
    await open(tester);
    await sayYesToBoth(tester);
    await signIn(tester, 1);
    await tester.runAsync(app.held<ProfileController>().getUserInfo);
    await signOut(tester);

    app.shop.answers[AppConstants.loginUri] = (_) {
      app.shop.isOutOfReach = false;
      Timer.run(() => app.shop.isOutOfReach = true);
      return <String, Object>{'token': 'pass of 2', 'message': 'welcome'};
    };
    app.shop.answers[AppConstants.customerUri] = (_) => null;
    await tester.runAsync(() => app
        .held<AuthController>()
        .login('somebody', 'secret', 'email', FromPage.login));
    await tester.pump(const Duration(seconds: 1));
    expect(PrivacyConsent(app.settings).mayMeasure, isFalse);
    expect(PrivacyConsent(app.settings).headers, isEmpty);
    expect(button('privacy_yes'), findsNothing);

    // They leave before the shop could say it, and the first one is back: what lies there is nobody's any more.
    await signOut(tester);
    expect(PrivacyConsent(app.settings).answer, isNull);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('another country asks its own question in the same run',
      (tester) async {
    await open(tester);
    PrivacyAsksOnce.asked
      ..clear()
      ..add('another');
    app.held<ProfileController>().clearProfileData();
    await TheWholeApp.letItRun(tester);
    expect(measuring, findsOneWidget);
  });

  for (final bool starts in <bool>[true, false]) {
    testWidgets(
        'where the country asks nobody${starts ? ' and measures' : ''}, the row is there and takes a no',
        (tester) async {
      await open(tester,
          rule: <String, Object>{
            'ask': false,
            'starts_before_the_answer': starts,
          },
          page: const Scaffold(body: PrivacySettingsEntries()));
      // Where the shop sells in several countries, the row of offers by push is in the sheet of all channels.
      final int rows = StorefrontConfig.enabled ? 1 : 2;
      expect(
          find.text(words('en', starts ? 'yes' : 'no')), findsNWidgets(rows));
      expect(find.text(words('en', 'privacy_push_entry')),
          findsNWidgets(rows - 1));

      await tester.tap(find.text(words('en', 'privacy_measuring_entry')));
      await TheWholeApp.letItRun(tester);
      await tester.tap(button(starts ? 'privacy_no' : 'privacy_yes'));
      await TheWholeApp.letItRun(tester);
      expect(PrivacyConsent(app.settings).answer, !starts);
      expect(PrivacyConsent(app.settings).mayMeasure, !starts);
      expect(find.text(words('en', starts ? 'no' : 'yes')), findsOneWidget);
      expect(find.text(words('en', starts ? 'yes' : 'no')),
          findsNWidgets(rows - 1));
    });
  }
}
