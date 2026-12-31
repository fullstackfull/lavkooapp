import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/services/deep_link_resolver.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';
import 'the_whole_app.dart';

/// The link of a person of the shop was opened in the app: the shop's word for it goes with the requests that follow, after a yes and only
/// for the customer who opened it.
void main() {
  late TheWholeApp app;
  final String word = '7.1700000000.${'a1' * 16}';
  final Uri link = Uri.parse('https://shop.test/go/abc');

  Future<void> open(WidgetTester tester,
      {bool starts = false, Object? reference}) async {
    app = await TheWholeApp.of(tester, settings: <String, Object>{
      AppConstants.privacyRule: jsonEncode(
          <String, Object>{'ask': true, 'starts_before_the_answer': starts}),
    });
    app.shop.answers[AppConstants.deepLinkResolveUri] =
        (_) => <String, Object?>{
              'target': 'home',
              'attribution': <String, Object>{},
              'creator': <String, Object?>{
                'name': 'Noura',
                'reference': reference ?? word
              },
            };
    await ScreenHarness.open(tester,
        screen: const Scaffold(), providers: app.providers);
    await tester.runAsync(
        () => DeepLinkResolver(dioClient: di.sl<DioClient>()).resolve(link));
  }

  /// What the next request carries.
  Future<Object?> said(WidgetTester tester) async {
    await tester.runAsync(() => di.sl<DioClient>().get('/api/v1/any'));
    return app.shop
        .askedAt('/any')
        .last
        .headers[AppConstants.creatorReferenceHeader];
  }

  Future<void> answer(WidgetTester tester, {required bool yes}) async {
    await tester.runAsync(() => PrivacyConsent(app.settings).say(yes: yes));
    di.sl<DioClient>().updateHeader(null, null);
  }

  testWidgets('nothing of it is sent or written down before a yes',
      (tester) async {
    await open(tester);
    expect(await said(tester), isNull);
    expect(app.settings.containsKey(AppConstants.creatorReference), isFalse);

    await answer(tester, yes: true);
    expect(await said(tester), word);
    expect(app.settings.containsKey(AppConstants.creatorReference), isTrue);
  });

  testWidgets('a no takes it away for good', (tester) async {
    await open(tester);
    await answer(tester, yes: true);
    await answer(tester, yes: false);
    expect(await said(tester), isNull);
    expect(app.settings.containsKey(AppConstants.creatorReference), isFalse);
    await answer(tester, yes: true);
    expect(await said(tester), isNull);
  });

  testWidgets('it stays behind when the customer signs out', (tester) async {
    await open(tester, starts: true);
    app.shop.answers[AppConstants.loginUri] =
        (_) => <String, Object>{'token': 'pass', 'message': 'welcome'};
    await tester.runAsync(() => app
        .held<AuthController>()
        .login('somebody', 'secret', 'email', FromPage.login));
    await TheWholeApp.letItRun(tester);
    expect(await said(tester), word);
    await tester.runAsync(app.held<AuthController>().clearSharedData);
    di.sl<DioClient>().updateHeader(null, null);
    expect(await said(tester), isNull);
  });

  testWidgets('what is no word of the shop is not taken', (tester) async {
    for (final Object other in <Object>[8, 'x', '$word\r\nX-Other: 1']) {
      await open(tester, starts: true, reference: other);
      expect(await said(tester), isNull, reason: '$other');
    }
  });
}
