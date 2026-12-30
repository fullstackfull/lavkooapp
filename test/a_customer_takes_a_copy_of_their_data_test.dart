import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/screens/profile_screen1.dart';
import 'package:syriapharmacy/features/profile/widgets/delete_account_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';

import 'app_screen_harness.dart';
import 'the_apps_letters.dart';
import 'the_whole_app.dart';

/// The account page: a copy of what the shop keeps of the customer, and what is said before the account is closed.
void main() {
  setUpAll(readTheAppsLetters);

  const String copy = 'customer/data-copy';
  const MethodChannel share = MethodChannel('dev.fluttercommunity.plus/share');
  late TheWholeApp app;
  late Object? told;

  ResponseBody refusal(int status, String message) => ResponseBody.fromString(
          jsonEncode(<String, String>{'message': message}), status,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          });

  Map<String, Object?> state(String name, [DateTime? until]) =>
      <String, Object?>{
        'state': name,
        'ready_at': null,
        'expires_at': until?.toUtc().toIso8601String(),
      };

  Future<void> open(WidgetTester tester, Object? first,
      {Size size = const Size(390, 1800), String language = 'en'}) async {
    told = first;
    app = await TheWholeApp.of(tester,
        settings: const <String, Object>{'user_login_token': 'pass'});
    app.shop.answers['customer/info'] = (_) => const <String, Object>{
          'id': 7,
          'f_name': 'Sara',
          'l_name': 'Example',
          'phone': '+966500000000',
          'email': 'sara@example.test',
        };
    app.shop.answers[copy] = (RequestOptions asked) =>
        asked.method == 'POST' ? told = state('preparing') : told;
    await ScreenHarness.open(tester,
        screen: const SizedBox(),
        screenSize: size,
        locale: Locale(language),
        providers: app.providers);
    final BuildContext below = tester.element(find.byType(SizedBox).first);
    Navigator.of(below)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen1()));
    await tester.pump();
    await tester
        .runAsync(() => app.held<ProfileController>().getUserInfo(below));
    await TheWholeApp.letItRun(tester);
  }

  Finder says(String key) => find.text(words('en', key));

  Future<void> touch(WidgetTester tester, String key) async {
    await tester.ensureVisible(says(key));
    await tester.tap(says(key));
    await TheWholeApp.letItRun(tester);
  }

  testWidgets('it is asked for, prepared, and looked for on the way back',
      (tester) async {
    await open(tester, state('none'));
    await touch(tester, 'ask_for_a_copy_of_your_data');
    expect(says('your_copy_is_being_prepared'), findsOneWidget);
    expect(app.shop.askedAt(copy).last.method, 'POST');
    expect(app.shop.askedAt(copy).last.headers['Authorization'], 'Bearer pass');

    final DateTime until = DateTime(2031, 3, 9, 12);
    told = state('ready', until);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await TheWholeApp.letItRun(tester);
    expect(
        find.text(words('en', 'your_copy_is_ready_until')
            .replaceFirst('{day}', DateConverter.dayAndMonthOf(until))),
        findsOneWidget);
  });

  testWidgets('it is handed on as a file, which does not stay on the phone',
      (tester) async {
    await open(tester, state('ready'));
    app.shop.answers['$copy/download'] =
        (_) => ResponseBody.fromString('{"orders":[7]}', 200);
    String? path;
    String? inside;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(share,
        (MethodCall asked) async {
      path = ((asked.arguments as Map)['paths'] as List).single as String;
      inside = File(path!).readAsStringSync();
      return 'com.example/taken';
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(share, null));

    await touch(tester, 'your_copy_is_ready');
    expect(inside, '{"orders":[7]}');
    expect(File(path!).existsSync(), isFalse);
    expect(says('your_copy_is_ready'), findsOneWidget);
  });

  testWidgets('one that is gone is said to be, and can be asked for again',
      (tester) async {
    await open(tester, state('ready'));
    app.shop.answers['$copy/download'] = (_) => refusal(404, 'none');
    told = state('none');
    await touch(tester, 'your_copy_is_ready');
    expect(says('your_copy_is_gone_ask_again'), findsOneWidget);
    expect(says('ask_for_a_copy_of_your_data'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('one who asked too often is told so', (tester) async {
    await open(tester, state('none'));
    app.shop.answers[copy] = (_) => refusal(429, 'Too Many Attempts.');
    await touch(tester, 'ask_for_a_copy_of_your_data');
    expect(says('too_many_requests'), findsOneWidget);
    expect(says('ask_for_a_copy_of_your_data'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a shop that writes none offers none', (tester) async {
    await open(tester, refusal(404, 'Not found'));
    expect(says('a_copy_of_your_data'), findsNothing);
    expect(says('delete_account'), findsOneWidget);
  });

  for (final String language in const <String>['en', 'ar']) {
    testWidgets(
        'what goes and what stays is said before the account goes, in $language',
        (tester) async {
      await open(tester, state('none'),
          size: const Size(320, 568), language: language);
      final Finder row = find.text(words(language, 'delete_account'));
      await tester.scrollUntilVisible(row, 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(row);
      await TheWholeApp.letItRun(tester);
      expect(
          find.textContaining(words(
              language, 'what_goes_and_what_stays_when_an_account_closes')),
          findsOneWidget);
      expect(tester.getSize(find.byType(DeleteAccountBottomSheet)).height,
          greaterThan(568 * 9 / 16),
          reason: 'the sheet takes the room its words need');
      await tester.tap(find.text(words(language, 'cancel')).last);
      await TheWholeApp.letItRun(tester);
      expect(app.shop.askedAt('account-delete/7'), isEmpty);
    });
  }
}
