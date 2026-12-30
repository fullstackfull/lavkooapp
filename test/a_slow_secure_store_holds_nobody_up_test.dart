import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/dashboard/screens/dashboard_screen.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';
import 'the_apps_letters.dart';
import 'the_whole_app.dart';

/// Fails at every read.
class _Broken extends TestFlutterSecureStoragePlatform {
  _Broken(super.data);

  @override
  Future<String?> read(
          {required String key, required Map<String, String> options}) =>
      Future<String?>.error(PlatformException(code: 'KeyStoreException'));
}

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

  const Map<String, String> aGuest = <String, String>{
    AppConstants.guestSecret: 'the secret'
  };
  const Map<String, Object> theirNumber = <String, Object>{
    AppConstants.guestId: '12',
    AppConstants.guestCartId: '12',
  };

  Future<void> open(WidgetTester tester, Map<String, String> kept,
      {Map<String, Object> settings = const <String, Object>{},
      FlutterSecureStoragePlatform? broken}) async {
    store = _Slow(<String, String>{...kept});
    app = await TheWholeApp.of(tester,
        secureStore: broken ?? store,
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
    await open(tester, aGuest, settings: theirNumber);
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

  /// The basket asked for again, and long enough for whatever waits for the store.
  Future<void> askForTheBasket(WidgetTester tester) async {
    // The shop serves a guest who can prove to be the one they name.
    app.shop.answers['/cart'] = (RequestOptions asked) {
      final Object? proof = asked.headers[AppConstants.guestProofHeader];
      final bool isProven = switch (asked.uri.queryParameters['guest_id']) {
        '12' => proof == 'the secret',
        '77' => proof == 'new',
        _ => true,
      };
      return isProven
          ? const <Object>[]
          : ResponseBody.fromString('{"message":"Unauthorized"}', 401,
              headers: <String, List<String>>{
                  Headers.contentTypeHeader: <String>[Headers.jsonContentType],
                });
    };
    unawaited(app
        .held<CartController>()
        .getCartData(tester.element(find.byType(DashBoardScreen))));
    for (int second = 0; second < 6; second++) {
      await TheWholeApp.letItRun(tester, turns: 4);
      await tester.pump(const Duration(seconds: 1));
    }
    await app.letItFinish(tester);
  }

  /// Which guest the basket was given to last, and what proved it.
  (String?, Object?) served() {
    final RequestOptions last = app.shop.askedAt('/cart').last;
    return (
      last.uri.queryParameters['guest_id'],
      last.headers[AppConstants.guestProofHeader]
    );
  }

  testWidgets('a guest whose secret is broken for good may buy as a new one',
      (tester) async {
    await open(tester, aGuest,
        settings: theirNumber, broken: _Broken(<String, String>{...aGuest}));
    await askForTheBasket(tester);
    expect(app.settings.getString(AppConstants.guestId), '77');
    expect(served(), ('77', 'new'));
  });

  testWidgets(
      'a store that is silent for a second start is not waited for any more',
      (tester) async {
    await open(tester, aGuest, settings: theirNumber);
    await askForTheBasket(tester);
    expect(app.settings.getString(AppConstants.guestId), '12',
        reason: 'it may still answer');

    await tester.pumpWidget(const SizedBox());
    await open(tester, aGuest, settings: <String, Object>{
      for (final String key in app.settings.getKeys())
        key: app.settings.get(key)!,
    });
    await askForTheBasket(tester);
    expect(app.settings.getString(AppConstants.guestId), '77');
    expect(served(), ('77', 'new'));
  });

  testWidgets(
      'a guest who is refused before their secret came stays that guest',
      (tester) async {
    await open(tester, aGuest, settings: theirNumber);
    Timer(const Duration(seconds: 1), store.opens.complete);
    await askForTheBasket(tester);
    expect(app.settings.getString(AppConstants.guestId), '12');
    expect(app.shop.askedAt('get-guest-id'), isEmpty);
    expect(served(), ('12', 'the secret'));
  });
}
