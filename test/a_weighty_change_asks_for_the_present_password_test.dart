import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/screens/profile_screen1.dart';

import 'app_screen_harness.dart';
import 'the_apps_letters.dart';
import 'the_whole_app.dart';

const String _sentence =
    'Enter your present password too, or sign in again and make the change within 15 minutes.';

/// The account page over the app's own controllers. The shop saves another password or address only with [present].
void main() {
  setUpAll(readTheAppsLetters);

  const String present = 'the old one';
  late List<Map<String, String>> sent;
  late bool wantsIt;

  Future<void> open(WidgetTester tester) async {
    sent = <Map<String, String>>[];
    wantsIt = true;
    final TheWholeApp app = await TheWholeApp.of(tester,
        settings: const <String, Object>{'user_login_token': 'pass'});
    app.shop.answers['customer/info'] = (_) => const <String, Object>{
          'id': 7,
          'f_name': 'Sara',
          'l_name': 'Example',
          'phone': '+966500000000',
          'email': 'sara@example.test',
        };
    await ScreenHarness.open(tester,
        screen: const SizedBox(),
        screenSize: const Size(390, 1800),
        providers: app.providers);
    final BuildContext below = tester.element(find.byType(SizedBox).first);
    Navigator.of(below)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen1()));
    await tester.pump();
    await tester
        .runAsync(() => app.held<ProfileController>().getUserInfo(below));
    await TheWholeApp.letItRun(tester);
  }

  Finder field(String name) => find.byWidgetPredicate((Widget one) =>
      one is CustomTextFieldWidget && one.labelText == words('en', name));

  Future<void> write(WidgetTester tester, String name, String text) =>
      tester.enterText(
          find.descendant(of: field(name), matching: find.byType(TextField)),
          text);

  Future<void> save(WidgetTester tester) => http.runWithClient(() async {
        await tester.tap(find.text(words('en', 'update_profile')));
        await TheWholeApp.letItRun(tester);
        await tester.pump(const Duration(seconds: 1));
      },
          () => MockClient.streaming((http.BaseRequest request, _) async {
                final Map<String, String> fields =
                    (request as http.MultipartRequest).fields;
                sent.add(fields);
                final bool isRefused =
                    wantsIt && fields['current_password'] != present;

                return http.StreamedResponse(
                    Stream<List<int>>.value(utf8.encode(jsonEncode(isRefused
                        ? <String, Object>{
                            'errors': <Object>[
                              <String, String>{
                                'error_code': 'current_password',
                                'message': _sentence,
                              }
                            ]
                          }
                        : const <String, String>{'message': 'saved'}))),
                    isRefused ? 403 : 200);
              }));

  testWidgets('a shop that wants none is asked as ever', (tester) async {
    await open(tester);
    expect(field('present_password'), findsNothing);
    wantsIt = false;
    await write(tester, 'first_name', 'Noura');
    await save(tester);
    expect(sent.single['f_name'], 'Noura');
    expect(sent.single, isNot(contains('current_password')));
    expect(find.byType(ProfileScreen1), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the field stands there once the shop wants it, and why',
      (tester) async {
    await open(tester);
    await write(tester, 'email', 'noura@example.test');
    await save(tester);
    expect(field('present_password'), findsOneWidget);
    expect(find.text(_sentence), findsWidgets);
    expect(find.text('noura@example.test'), findsOneWidget,
        reason: 'what was typed stays');

    // Whoever knows no password signed in again meanwhile: the same press goes through without one.
    await save(tester);
    expect(sent, hasLength(2), reason: 'nothing was taken as saved');
    expect(sent.last['email'], 'noura@example.test');

    await write(tester, 'present_password', present);
    await save(tester);
    expect(sent.last['current_password'], present);
    expect(find.byType(ProfileScreen1), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });
}
