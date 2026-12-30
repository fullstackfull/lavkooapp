import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
// ignore: implementation_imports
import 'package:go_router/src/misc/inherited_router.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/screens/profile_screen1.dart';
import 'package:syriapharmacy/features/profile/widgets/delete_account_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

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
  late GoRouter router;

  ResponseBody refusal(int status, String message) => ResponseBody.fromString(
          jsonEncode(<String, String>{'message': message}), status,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          });

  Map<String, Object?> state(String name, [DateTime? until, int? hoursOld]) =>
      <String, Object?>{
        'state': name,
        'ready_at': hoursOld == null
            ? null
            : DateTime.now()
                .subtract(Duration(hours: hoursOld))
                .toUtc()
                .toIso8601String(),
        'expires_at': until?.toUtc().toIso8601String(),
      };

  Future<void> open(WidgetTester tester, Object? first,
      {Size size = const Size(390, 1800), String language = 'en'}) async {
    told = first;
    router = GoRouter(routes: <RouteBase>[
      GoRoute(path: '/:anywhere(.*)', builder: (_, __) => const SizedBox())
    ]);
    addTearDown(router.dispose);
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
        providers: <SingleChildWidget>[
          SingleChildBuilder(
              builder: (_, Widget? below) =>
                  InheritedGoRouter(goRouter: router, child: below!)),
          ...app.providers,
        ]);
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

  testWidgets('one of today is not asked for a second time', (tester) async {
    await open(tester, state('ready', null, 23));
    expect(says('your_copy_is_ready'), findsOneWidget);
    expect(says('ask_for_a_newer_copy'), findsNothing);
  });

  testWidgets('a newer one can be asked for once the shop would write it',
      (tester) async {
    await open(tester, state('ready', null, 25));
    expect(says('your_copy_is_ready'), findsOneWidget);
    await touch(tester, 'ask_for_a_newer_copy');
    expect(app.shop.askedAt(copy).last.method, 'POST');
    expect(says('your_copy_is_being_prepared'), findsOneWidget);
    expect(says('ask_for_a_newer_copy'), findsNothing);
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

    // It does not take away what the newer one does either, so nothing of it is said.
    await touch(tester, 'delete_account');
    expect(says('want_to_delete_account'), findsOneWidget);
    expect(
        find.textContaining(
            words('en', 'what_goes_and_what_stays_when_an_account_closes')),
        findsNothing);
  });

  testWidgets('an account that was closed is left, with the sheet put away',
      (tester) async {
    await open(tester, state('none'));
    app.shop.answers['account-delete/7'] =
        (_) => const <String, Object>{'message': 'closed'};
    await touch(tester, 'delete_account');
    app.shop.hold = Completer<void>();
    await tester.tap(says('delete'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.held<AuthController>().isLoggedIn(), isTrue);
    await tester.tapAt(const Offset(195, 20));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DeleteAccountBottomSheet), findsNothing);

    app.shop.hold!.complete();
    app.shop.hold = null;
    await TheWholeApp.letItRun(tester);
    expect(app.held<AuthController>().isLoggedIn(), isFalse);
    expect(app.held<ProfileController>().userInfoModel, isNull);
    expect(router.routeInformationProvider.value.uri.path,
        RouterHelper.loginScreen);
    await app.letItFinish(tester);
    await tester.pump(const Duration(seconds: 10));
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
