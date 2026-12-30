import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/services/splash_service_interface.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/utill/home_country.dart';

/// A server of the time before the port: it lists its currencies by their numbers, and the shop's own is not the first of them.
class _ServerThatListsThePoundFirst implements SplashServiceInterface {
  String kept = '';

  @override
  Future<dynamic> getConfig() async =>
      ApiResponseModel.withSuccess(Response<dynamic>(
        requestOptions: RequestOptions(path: '/config'),
        statusCode: 200,
        data: <String, dynamic>{
          'system_default_currency': 9,
          'currency_list': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 8,
              'name': 'Syrian Pound',
              'symbol': 'SYP',
              'code': 'SYP',
              'status': 1,
              'exchange_rate': 13000,
            },
            <String, dynamic>{
              'id': 9,
              'name': 'Iraqi Dinar',
              'symbol': 'IQD',
              'code': 'IQD',
              'status': 1,
              'exchange_rate': 1310,
            },
          ],
        },
      ));

  @override
  Future<dynamic> getBusinessPages(String type) async =>
      ApiResponseModel.withError('not asked for here');

  @override
  String getCurrency() => '';

  @override
  void setCurrency(String currencyCode) => kept = currencyCode;

  @override
  void initSharedData() {}

  @override
  void disableIntro() {}

  @override
  bool? showIntro() => false;

  @override
  void hearWhereTheShopSells(
      {required bool inSeveralCountries, required bool nothingIsShownYet}) {}
}

/// The app was first written for a shop of Syria and took the pound wherever a server listed it before the shop's own money, so a shop of
/// Iraq could show its dinars as pounds.
void main() {
  late AppDatabase database;
  late SharedPreferences preferences;
  late SplashController controller;
  final HomeCountry home = HomeCountry.current;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    HomeCountry.current = home;
    controller.dispose();
    await database.close();
  });

  Future<_ServerThatListsThePoundFirst> openIn(
      WidgetTester tester, HomeCountry country) async {
    HomeCountry.current = country;
    final server = _ServerThatListsThePoundFirst();
    controller = SplashController(
        splashServiceInterface: server, localDatabase: database);
    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeController>.value(
        value: ThemeController(sharedPreferences: preferences),
        child: MaterialApp(
            navigatorKey: navigatorKey, home: const Scaffold(body: SizedBox())),
      ),
    );
    await controller.initConfig(navigatorKey.currentContext!, null, null);
    await tester.pumpAndSettle();

    return server;
  }

  testWidgets(
      'a shop of Iraq shows its dinars though the pound is listed first',
      (WidgetTester tester) async {
    final server =
        await openIn(tester, const HomeCountry(code: 'IQ', currency: 'IQD'));

    expect(controller.myCurrency?.code, 'IQD');
    expect(server.kept, 'IQD');
  });

  testWidgets('a shop of Syria goes on showing the pound',
      (WidgetTester tester) async {
    final server =
        await openIn(tester, const HomeCountry(code: 'SY', currency: 'SYP'));

    expect(controller.myCurrency?.code, 'SYP');
    expect(server.kept, 'SYP');
  });
}
