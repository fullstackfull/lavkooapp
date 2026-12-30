import 'dart:async';

import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/dashboard/screens/dashboard_screen.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';
import 'the_apps_letters.dart';
import 'the_whole_app.dart';

/// Gives nothing before [opens].
class _Slow extends TestFlutterSecureStoragePlatform {
  _Slow(super.data);

  final Completer<void> opens = Completer<void>();

  @override
  Future<String?> read(
      {required String key, required Map<String, String> options}) async {
    await opens.future;
    return super.read(key: key, options: options);
  }
}

/// The app over a phone whose secure store needs longer than the start waits for it.
void main() {
  setUpAll(readTheAppsLetters);

  late TheWholeApp app;
  late _Slow store;

  Future<void> open(WidgetTester tester, Map<String, String> kept,
      {Map<String, Object> settings = const <String, Object>{}}) async {
    store = _Slow(<String, String>{...kept});
    app = await TheWholeApp.of(tester,
        secureStore: store,
        settings: <String, Object>{
          for (final String key in kept.keys) 'kept_securely_$key': true,
          ...settings,
        });
    app.shop.answers['get-guest-id'] =
        (_) => const <String, Object>{'guest_id': 77, 'guest_secret': 'new'};
    await ScreenHarness.open(tester,
        screen: const DashBoardScreen(pageIndex: 3),
        screenSize: const Size(420, 1400),
        providers: app.providers);
    await TheWholeApp.letItRun(tester);
  }

  testWidgets('a customer is there as soon as the phone gives their pass',
      (tester) async {
    await open(tester,
        const <String, String>{AppConstants.userLoginToken: 'the pass'});
    expect(app.held<AuthController>().isLoggedIn(), isFalse);
    final Finder signOut = find.text(words('en', 'sign_out'));
    expect(signOut, findsNothing);
    app.shop.asked.clear();

    store.opens.complete();
    await TheWholeApp.letItRun(tester);
    expect(signOut, findsWidgets);
    expect(app.shop.asked, isNotEmpty);
    expect(app.shop.asked.last.headers['Authorization'], 'Bearer the pass');
    expect(app.shop.askedAt('customer/info'), isNotEmpty);
    await app.letItFinish(tester);
  });

  testWidgets('a guest whose secret has not come stays that guest',
      (tester) async {
    await open(tester, const <String, String>{
      AppConstants.guestSecret: 'the secret'
    }, settings: const <String, Object>{
      AppConstants.guestId: '12',
      AppConstants.guestCartId: '12',
    });
    await tester.runAsync(app.held<AuthController>().getGuestIdUrl);
    expect(app.shop.askedAt('get-guest-id'), isEmpty);
    expect(app.settings.getString(AppConstants.guestId), '12');

    store.opens.complete();
    await TheWholeApp.letItRun(tester);
    expect(di.sl<DioClient>().guestHeaders.values, <String>['the secret']);
    await tester.runAsync(app.held<AuthController>().getGuestIdUrl);
    expect(app.shop.askedAt('get-guest-id'), hasLength(1),
        reason: 'once it is known who they are, they may become another');
    await app.letItFinish(tester);
  });
}
