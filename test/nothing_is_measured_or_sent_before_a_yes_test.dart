import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/marketing/domain/models/marketing_consent_block.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_decision.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/features/privacy/widgets/privacy_asks_once.dart';
import 'package:syriapharmacy/features/privacy/widgets/privacy_settings_entries.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/services/meta_tracking_service.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

/// What the rule of a country about being asked does in the app: the header of every request, the events for advertising, the topic of the
/// offers, and the question itself.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const Map<String, Object> asksFirst = <String, Object>{
    'ask': true,
    'starts_before_the_answer': false,
    'header': 'X-Privacy-Consent',
    'accepted': 'accepted',
    'refused': 'refused',
    'days': 180,
  };
  final Map<String, Object> tellsOnly = <String, Object>{
    ...asksFirst,
    'starts_before_the_answer': true,
  };

  late SharedPreferences settings;

  Future<PrivacyConsent> phone(
      [Map<String, Object> holds = const <String, Object>{}]) async {
    SharedPreferences.setMockInitialValues(holds);
    settings = await SharedPreferences.getInstance();
    return PrivacyConsent(settings);
  }

  group('the answer', () {
    test(
        'a shop without a rule asks nothing, sends nothing and measures nothing',
        () async {
      final PrivacyConsent consent = await phone();
      await consent.hear(null);
      expect(consent.isToBeAsked, isFalse);
      expect(consent.headers, isEmpty);
      expect(consent.mayMeasure, isFalse);
    });

    test('before an answer it is none, whatever the shop starts with',
        () async {
      final PrivacyConsent consent = await phone();
      await consent.hear(asksFirst);
      expect(consent.isToBeAsked, isTrue);
      expect(consent.headers, isEmpty);
      expect(consent.mayMeasure, isFalse);

      expect(await consent.hear(tellsOnly), isTrue);
      expect(consent.isToBeAsked, isTrue);
      expect(consent.headers, isEmpty, reason: 'nobody says yes for them');
      expect(consent.mayMeasure, isTrue);
    });

    test('a yes and a no are said, and either ends the question', () async {
      final PrivacyConsent consent = await phone();
      await consent.hear(tellsOnly);

      await consent.say(yes: false);
      expect(consent.isToBeAsked, isFalse);
      expect(consent.headers, <String, String>{'X-Privacy-Consent': 'refused'});
      expect(consent.mayMeasure, isFalse);

      await consent.say(yes: true);
      expect(
          consent.headers, <String, String>{'X-Privacy-Consent': 'accepted'});
      expect(consent.mayMeasure, isTrue);
    });

    test(
        'after its days a yes is none any more and a no still holds; both are asked about again',
        () async {
      await phone();
      final DateTime then = DateTime.utc(2026, 1, 1);
      final PrivacyConsent before = PrivacyConsent(settings, now: () => then);
      final PrivacyConsent after = PrivacyConsent(settings,
          now: () => then.add(const Duration(days: 180)));
      await before.hear(asksFirst);

      await before.say(yes: true);
      expect(before.mayMeasure, isTrue);
      expect(after.mayMeasure, isFalse);
      expect(after.headers, isEmpty);
      expect(after.isToBeAsked, isTrue);

      await before.say(yes: false);
      expect(after.headers['X-Privacy-Consent'], 'refused');
      expect(after.isToBeAsked, isTrue);
    });

    test('settings that cannot be read are no answer', () async {
      final PrivacyConsent consent = await phone(<String, Object>{
        AppConstants.privacyRule: jsonEncode(asksFirst),
        AppConstants.privacyAnswer: '{broken',
      });
      expect(consent.answer, isNull);
      expect(consent.isToBeAsked, isTrue);
      expect(consent.mayMeasure, isFalse);
    });

    test('every request says it once it is given, an upload too', () async {
      final PrivacyConsent consent = await phone();
      await consent.hear(asksFirst);
      final DioClient client = DioClient('https://shop.test', Dio(),
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: settings);
      Object? said() => client.dio!.options.headers['X-Privacy-Consent'];
      expect(said(), isNull);

      await consent.say(yes: false);
      client.updateHeader(null, null);
      expect(said(), 'refused');
      expect(client.uploadHeaders['X-Privacy-Consent'], 'refused');

      final DioClient nextStart = DioClient('https://shop.test', Dio(),
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: settings);
      expect(nextStart.dio!.options.headers['X-Privacy-Consent'], 'refused');
    });
  });

  group('Meta', () {
    late List<MethodCall> told;
    late PrivacyConsent consent;

    ConfigModel config({bool? enabled = true, bool? search = true}) =>
        ConfigModel()
          ..metaAppTracking = MetaAppTracking.fromJson(<String, dynamic>{
            for (final String platform in <String>['android', 'ios'])
              platform: <String, dynamic>{
                if (enabled != null) 'enabled': enabled,
                'events': <String, dynamic>{
                  if (search != null) 'search': search
                },
              },
          });

    Future<List<String>> events(ConfigModel shop) async {
      await MetaTrackingService().updateConfig(shop);
      told.clear();
      await MetaTrackingService().logSearch(searchString: 'cream');
      return <String>[
        for (final MethodCall call in told)
          if (call.method == 'logEvent')
            '${(call.arguments as Map<Object?, Object?>)['name']}',
      ];
    }

    Object? lastOf(String method) =>
        told.lastWhere((MethodCall call) => call.method == method).arguments;

    setUp(() async {
      told = <MethodCall>[];
      consent = await phone();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('flutter.oddbit.id/facebook_app_events'),
              (MethodCall call) async {
        told.add(call);
        return null;
      });
      MetaTrackingService().initialize(
          dioClient: DioClient(
              'https://shop.test', Dio()..httpClientAdapter = _Silent(),
              loggingInterceptor: LoggingInterceptor(),
              sharedPreferences: settings),
          settings: settings);
      expect(told, isEmpty, reason: 'a start sends nothing');
    });

    test(
        'hears of an event only with the shop, the event and the customer for it',
        () async {
      await consent.hear(asksFirst);
      expect(await events(config()), isEmpty, reason: 'not answered');

      await consent.say(yes: true);
      expect(await events(config()), <String>['fb_mobile_search']);
      expect(await events(config(enabled: false)), isEmpty);
      expect(await events(config(enabled: null)), isEmpty,
          reason: 'what is not said is a no');
      expect(await events(config(search: null)), isEmpty);
      expect(await events(config(search: false)), isEmpty);
      expect(await events(ConfigModel()), isEmpty);

      await consent.say(yes: false);
      expect(await events(config()), isEmpty);
    });

    test('goes on until a no where the country has it so', () async {
      await consent.hear(tellsOnly);
      expect(await events(config()), <String>['fb_mobile_search']);
      await consent.say(yes: false);
      expect(await events(config()), isEmpty);
    });

    test('does nothing by itself but after a yes, and stops with a no',
        () async {
      await consent.hear(tellsOnly);
      await MetaTrackingService().updateConfig(config());
      expect(lastOf('setAutoLogAppEventsEnabled'), isFalse);
      expect(lastOf('setAdvertiserTracking'),
          <String, dynamic>{'enabled': false, 'collectId': false});

      await consent.say(yes: true);
      await MetaTrackingService().follow();
      expect(lastOf('setAutoLogAppEventsEnabled'), isTrue);
      expect(
          (lastOf('setAdvertiserTracking') as Map<Object?, Object?>)['enabled'],
          isTrue);

      await consent.say(yes: false);
      await MetaTrackingService().follow();
      expect(lastOf('setAutoLogAppEventsEnabled'), isFalse);
      expect(lastOf('setAdvertiserTracking'),
          <String, dynamic>{'enabled': false, 'collectId': false});
    });

    test('the window of the iPhone comes after the yes of the app', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      int windows = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app_tracking_transparency'),
              (MethodCall call) async {
        if (call.method == 'requestTrackingAuthorization') windows++;
        // Not asked yet, then refused.
        return call.method == 'getTrackingAuthorizationStatus' ? 0 : 2;
      });

      await consent.hear(tellsOnly);
      await MetaTrackingService().updateConfig(config());
      expect(windows, 0);

      await consent.say(yes: true);
      await MetaTrackingService().follow();
      expect(windows, 1);
      expect(lastOf('setAdvertiserTracking'),
          <String, dynamic>{'enabled': false, 'collectId': false},
          reason: 'the person refused in the window');
      debugDefaultTargetPlatformOverride = null;
    });

    test('is kept quiet by the build itself until the app has asked', () {
      final String plist = File('ios/Runner/Info.plist').readAsStringSync();
      final String manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      for (final String what in <String>[
        'AutoLogAppEventsEnabled',
        'AdvertiserIDCollectionEnabled',
      ]) {
        expect(plist, matches(RegExp('<key>Facebook$what</key>\\s*<false/>')));
        expect(
            manifest,
            matches(RegExp(
                'com\\.facebook\\.sdk\\.$what"\\s*android:value="false"')));
      }
    });
  });

  group('the topic of the offers, in a shop of one market', () {
    const StorefrontCountry here = StorefrontCountry.saudiArabia;
    late List<String> calls;

    StorefrontTopicSubscriber subscriber() {
      final StorefrontTopicSubscriber device =
          StorefrontTopicSubscriber.forDevice(settings, enabled: false);
      return StorefrontTopicSubscriber(
        subscribeToTopic: (String topic) async => calls.add('+$topic'),
        unsubscribeFromTopic: (String topic) async => calls.add('-$topic'),
        currentStorefront: () => here,
        availableStorefronts: () => const <StorefrontCountry>[],
        pushMarketingAllowed: device.pushMarketingAllowed,
        isAnswerAsked: device.isAnswerAsked,
        enabled: false,
      );
    }

    Future<List<String>> after(
        Future<void> Function(StorefrontTopicSubscriber) what) async {
      calls = <String>[];
      await what(subscriber());
      return calls;
    }

    Future<void> answer(bool yes, {DateTime? at}) =>
        MarketingConsentStore(settings).record(MarketingConsentDecision(
          market: here.code,
          channel: MarketingConsent.channelPush,
          purpose: MarketingConsent.purposeBroadcast,
          decision: yes
              ? MarketingConsent.decisionGranted
              : MarketingConsent.decisionWithdrawn,
          answeredAt: at ?? DateTime.now().toUtc(),
        ));

    const String topic = AppConstants.topic;

    test('a shop that asks nobody goes on as it did', () async {
      await phone();
      expect(await after((it) => it.apply()), <String>['+$topic']);
      expect(await after((it) => it.leaveEverything()), isEmpty);
    });

    test('is left where the country asks first, and joined with a yes',
        () async {
      final PrivacyConsent consent = await phone();
      await consent.hear(asksFirst);
      expect(await after((it) => it.apply()), <String>['-$topic']);

      await answer(true);
      expect(await after((it) => it.apply()), <String>['+$topic']);

      await answer(false);
      expect(await after((it) => it.apply()), <String>['-$topic']);
    });

    test('is joined before an answer only where the country has it so',
        () async {
      final PrivacyConsent consent = await phone();
      await consent.hear(tellsOnly);
      expect(await after((it) => it.apply()), <String>['+$topic']);

      await answer(false);
      expect(await after((it) => it.apply()), <String>['-$topic']);
    });

    test('is left with the sign-out, and not joined again by the next start',
        () async {
      final PrivacyConsent consent = await phone();
      await consent.hear(asksFirst);
      final DateTime then = DateTime.utc(2026, 1, 1);
      await answer(true, at: then);
      expect(await after((it) => it.leaveEverything()), <String>['-$topic']);

      await settings.setString(AppConstants.signedOutAt,
          then.add(const Duration(hours: 1)).toIso8601String());
      expect(await after((it) => it.apply()), <String>['-$topic']);

      await answer(true, at: then.add(const Duration(hours: 2)));
      expect(await after((it) => it.apply()), <String>['+$topic'],
          reason: 'whoever uses the phone now said yes');
    });
  });

  group('the question', () {
    late List<String> calls;

    Future<ScreenHarness> shop(
      WidgetTester tester, {
      required Widget screen,
      Map<String, Object>? rule = asksFirst,
      bool asksAboutPush = false,
      Locale locale = const Locale('en'),
    }) async {
      calls = <String>[];
      PrivacyAsksOnce.hasAsked = false;
      final ScreenHarness harness = await ScreenHarness.open(tester,
          screen: const SizedBox(),
          locale: locale,
          config: shopConfig()
            ..marketingConsent = asksAboutPush
                ? const MarketingConsentBlock(
                    purpose: 'broadcast',
                    channels: <String>['push'],
                    fields: <String, String>{'push': 'marketing_consent_push'})
                : null);
      settings = harness.preferences;
      await PrivacyConsent(settings).hear(rule);
      await di.sl.reset();
      di.sl
        ..registerSingleton<SharedPreferences>(settings)
        ..registerSingleton<DioClient>(DioClient(
            'https://shop.test', Dio()..httpClientAdapter = _Silent(),
            loggingInterceptor: LoggingInterceptor(),
            sharedPreferences: settings))
        ..registerSingleton<StorefrontTopicSubscriber>(
            StorefrontTopicSubscriber(
          subscribeToTopic: (String topic) async => calls.add('+$topic'),
          unsubscribeFromTopic: (String topic) async => calls.add('-$topic'),
          currentStorefront: () => harness.storefronts.current,
          availableStorefronts: () => const <StorefrontCountry>[],
          pushMarketingAllowed:
              StorefrontTopicSubscriber.forDevice(settings, enabled: false)
                  .pushMarketingAllowed,
          isAnswerAsked: (_) => true,
          enabled: false,
        ));
      addTearDown(di.sl.reset);
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushReplacement(MaterialPageRoute<void>(builder: (_) => screen));
      await _settle(tester);

      return harness;
    }

    Finder button(String key) => find.byKey(ValueKey<String>(key));

    testWidgets('is asked in the shop, with two buttons that are the same',
        (WidgetTester tester) async {
      await shop(tester,
          screen: const PrivacyAsksOnce(child: Scaffold(body: Text('shop'))));

      expect(find.text(words('en', 'privacy_measuring_title')), findsOneWidget);
      expect(tester.getSize(button('privacy_yes')),
          tester.getSize(button('privacy_no')));
      final CustomButton yes = tester.widget(button('privacy_yes'));
      final CustomButton no = tester.widget(button('privacy_no'));
      expect(<Object?>[yes.isBorder, yes.backgroundColor, yes.textColor],
          <Object?>[no.isBorder, no.backgroundColor, no.textColor]);
      expect(find.byType(Checkbox), findsNothing);
      expect(PrivacyConsent(settings).answer, isNull);
    });

    testWidgets('a no closes it, is kept and is said to the shop',
        (WidgetTester tester) async {
      await shop(tester,
          screen: const PrivacyAsksOnce(child: Scaffold(body: Text('shop'))));
      await tester.tap(button('privacy_no'));
      await _settle(tester);

      expect(button('privacy_no'), findsNothing);
      expect(PrivacyConsent(settings).answer, isFalse);
      expect(di.sl<DioClient>().dio!.options.headers['X-Privacy-Consent'],
          'refused');
    });

    testWidgets(
        'then offers by push are asked about, and their answer moves the topic',
        (WidgetTester tester) async {
      await shop(tester,
          asksAboutPush: true,
          screen: const PrivacyAsksOnce(child: Scaffold(body: Text('shop'))));
      await tester.tap(button('privacy_no'));
      await _settle(tester);
      expect(find.text(words('en', 'privacy_push_title')), findsOneWidget);
      expect(calls, isEmpty);

      await tester.tap(button('privacy_yes'));
      await _settle(tester);
      expect(calls, <String>['+${AppConstants.topic}']);
      expect(PrivacyConsent(settings).answer, isFalse,
          reason: 'the one answer is not the other');
      expect(find.byType(CustomButton), findsNothing);
    });

    testWidgets('a shop without a rule asks nothing and has no row for it',
        (WidgetTester tester) async {
      await shop(tester,
          rule: null,
          asksAboutPush: true,
          screen: const PrivacyAsksOnce(
              child: Scaffold(body: PrivacySettingsEntries())));
      expect(find.byType(CustomButton), findsNothing);
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('the settings show the answer and change it',
        (WidgetTester tester) async {
      await shop(tester,
          screen: const Scaffold(body: PrivacySettingsEntries()));
      await tester.tap(find.text(words('en', 'privacy_measuring_entry')));
      await _settle(tester);
      await tester.tap(button('privacy_yes'));
      await _settle(tester);
      expect(find.text(words('en', 'yes')), findsOneWidget);

      await tester.tap(find.text(words('en', 'privacy_measuring_entry')));
      await _settle(tester);
      await tester.tap(button('privacy_no'));
      await _settle(tester);
      expect(find.text(words('en', 'no')), findsOneWidget);
      expect(PrivacyConsent(settings).answer, isFalse);
    });

    /// No test builds the dashboard: it needs the providers of the whole app.
    test('stands over the shop and has its rows in the settings', () {
      expect(
          File('lib/features/dashboard/screens/dashboard_screen.dart')
              .readAsStringSync(),
          matches(RegExp(r'return PrivacyAsksOnce\(\s*child: ZoomDrawer\(')));
      expect(
          File('lib/features/setting/screens/settings_screen.dart')
              .readAsStringSync(),
          contains('const PrivacySettingsEntries()'));
    });

    test('is written in both languages', () {
      for (final String key in <String>[
        'privacy_measuring_title',
        'privacy_measuring_note',
        'privacy_measuring_entry',
        'privacy_push_title',
        'privacy_push_note',
        'privacy_push_entry',
      ]) {
        expect(words('en', key), isNotEmpty);
        expect(words('ar', key), matches(RegExp('[\u0600-\u06FF]')));
      }
    });
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (int turn = 0; turn < 8; turn++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

class _Silent implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString('{}', 200, headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      });

  @override
  void close({bool force = false}) {}
}
